--!strict
-- Baukasten für die Belohnungs-Anzeigen: Farben, Beschriftungen, Balken, Strahlenkranz, Konfetti, Töne.
local TweenService = game:GetService("TweenService")
local StarterGui = game:GetService("StarterGui")
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local PD: any = require(RS.Shared.PerkDaten)
local Leistung = require(script.Parent.Leistung)
local Glas = require(script.Parent.Glas)

local W = {}
W.BG = Color3.fromRGB(18, 23, 34)
W.BG2 = Color3.fromRGB(32, 40, 58)
W.AKZENT = Glas.AKZENT
W.COIN = Color3.fromRGB(255, 214, 0) -- Coin-Zahlen und Preise: knallgelb, damit man sie sofort sieht (Wunsch von Kaliber96)
W.GOLD = Color3.fromRGB(255, 198, 0) -- nur für Münzen, Beschläge der Kisten und Medaillen
W.WEISS = Color3.fromRGB(240, 244, 252)
W.GRAU = Color3.fromRGB(184, 195, 216) -- wie in Gui.luau: hell genug für durchsichtiges Glas
W.GRUEN = Color3.fromRGB(110, 226, 110)
W.BLAU = Color3.fromRGB(61, 200, 255)
W.FETT = Enum.Font.GothamBold
W.NORMAL = Enum.Font.GothamMedium
W.TITEL = Enum.Font.FredokaOne
W.MEDAILLE = { Color3.fromRGB(205, 127, 70), Color3.fromRGB(200, 212, 226), Color3.fromRGB(255, 200, 60), Color3.fromRGB(150, 236, 255) }

function W.neu(klasse: string, eigenschaften: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in eigenschaften do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local neu = W.neu
function W.rund(i: Instance, r: number?)
	neu("UICorner", { CornerRadius = UDim.new(0, r or 8) }, i)
end
function W.kreis(i: Instance)
	neu("UICorner", { CornerRadius = UDim.new(1, 0) }, i)
end
function W.strich(i: Instance, farbe: Color3, dicke: number?, durch: number?): any
	return neu("UIStroke", { Color = farbe, Thickness = dicke or 1.5, Transparency = durch or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, i)
end
-- Rote Schrift (Hausfarbe, Rubin-Lack, Mythisch) verschwimmt mit hellem Grund hinter dem Glas: Sie bekommt einen dunklen Umriss
function W.umriss(farbe: Color3?): number
	return if farbe and farbe.R > 0.9 and farbe.G < 0.4 and farbe.B < 0.5 then 0.3 else 1 -- 0,4: auch das Rot des Rangs „Titanenbrecher“ (Level 40 bis 49)
end
-- Beschriftung, die sich in ihren Kasten einpasst (Handy!): gross = größte Schriftgröße
function W.text(eltern: Instance, t: string, pos: UDim2, groesse: UDim2, gross: number, farbe: Color3?, z: number?, links: boolean?): any
	local l = neu("TextLabel", { BackgroundTransparency = 1, Text = t, Position = pos, Size = groesse, TextScaled = true, TextWrapped = true, Font = W.FETT, TextColor3 = farbe or W.WEISS,
		TextXAlignment = if links then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center, ZIndex = z or 12,
		TextStrokeColor3 = W.BG, TextStrokeTransparency = W.umriss(farbe) }, eltern)
	neu("UITextSizeConstraint", { MaxTextSize = gross, MinTextSize = 7 }, l)
	return l
end
-- Bild einer Belohnung, aus einfachen Flächen gezeichnet: "c" Coin (Goldmünze mit geprägtem Schädel), "gem" geschliffenes Juwel, "tok" Pass-Punkte (Erkennungsmarke mit Blechschädel), "schloss" Panzerschloss mit bösem Blick (gesperrt), "paket" Panzerkiste mit Zähnen (Überraschung),
-- "schaedel" geprägter Blechschädel in einer Farbe (Medaille, Meisterschaft, Erfolg), "auftrag" Steckbrief mit Einschüssen (Aufgabe).
-- Es passt sich mittig in den Kasten ein (anteil = Höhe im Verhältnis zum Kasten).
local GOLD, GOLD_HELL, GOLD_TIEF = Color3.fromRGB(255, 190, 0), Color3.fromRGB(255, 244, 72), Color3.fromRGB(226, 92, 0)
local SCHNITT = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.49, 1), NumberSequenceKeypoint.new(0.51, 0), NumberSequenceKeypoint.new(1, 0) })
function W.wert(eltern: Instance, art: string, z: number, anteil: number?, ton: Color3?): any
	local g = anteil or 0.72
	local k = neu("Frame", { Name = "Wert_" .. art, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(g, g), ZIndex = z }, eltern)
	neu("UIAspectRatioConstraint", { AspectRatio = 1 }, k)
	local wo = k
	local function flaeche(x: number, y: number, b: number, h: number, farbe: Color3, oben: number, ecke: number?, drehen: number?, durch: number?): any
		local f = neu("Frame", { BackgroundColor3 = farbe, BackgroundTransparency = durch or 0, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(b, h), Rotation = drehen or 0, ZIndex = z + oben }, wo)
		if ecke then neu("UICorner", { CornerRadius = UDim.new(ecke, 0) }, f) end
		return f
	end
	local function verlauf(f: any, hell: Color3, tief: Color3, winkel: number)
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		neu("UIGradient", { Color = ColorSequence.new(hell, tief), Rotation = winkel }, f)
	end
	-- Blechschädel: Schädeldach, Jochbein, Kiefer mit Zähnen, schräge Augenhöhlen mit Glut. x, y = Mitte, g = Größe
	local function schaedel(x: number, y: number, g: number, oben: number, hell: Color3, mittel: Color3, tief: Color3, loch: Color3, glut: Color3)
		local function f(dx: number, dy: number, b: number, h: number, farbe: Color3, hoch: number, ecke: number?, drehen: number?): any
			return flaeche(x + dx * g, y + dy * g, b * g, h * g, farbe, oben + hoch, ecke, drehen)
		end
		f(0, -0.12, 0.96, 0.78, tief, 0, 0.5) -- Kante ringsum
		f(0, 0.34, 0.6, 0.38, tief, 0, 0.2)
		verlauf(f(0, -0.13, 0.86, 0.68, mittel, 1, 0.5), hell, mittel, 75)
		f(0, 0.12, 0.74, 0.26, mittel, 1, 0.4)
		verlauf(f(0, 0.34, 0.5, 0.3, mittel, 1, 0.18), mittel, tief, 90)
		for _, s in { -1, 1 } do
			f(0.2 * s, 0.02, 0.29, 0.22, loch, 2, 0.35, -16 * s)
			f(0.18 * s, 0.04, 0.11, 0.1, glut, 3, 1)
			f(0.21 * s, -0.1, 0.36, 0.09, tief, 3, 0.4, -20 * s) -- Brauen aus Blech
			f(0.045 * s, 0.2, 0.06, 0.13, loch, 2, 0.4, 18 * s)
		end
		for i = -1, 1 do f(0.12 * i, 0.39, 0.035, 0.19, loch, 2, 0.4) end
		f(0, 0.33, 0.44, 0.03, loch, 2)
		f(-0.2, -0.36, 0.03, 0.17, tief, 2, 0.5, 24) -- Riss im Dach
		f(-0.17, -0.25, 0.03, 0.12, tief, 2, 0.5, -32)
		f(0.26, -0.3, 0.07, 0.07, tief, 2, 1) -- Niete
	end
	if art == "schaedel" then
		local c = ton or Color3.fromRGB(196, 206, 224)
		schaedel(0.5, 0.5, 1, 0, c:Lerp(Color3.new(1, 1, 1), 0.6), c, c:Lerp(Color3.new(0, 0, 0), 0.5), Color3.fromRGB(16, 18, 28), Color3.fromRGB(255, 96, 40))
	elseif art == "auftrag" then
		-- Steckbrief: vergilbtes Papier, schief angenagelt, der Kopf des Ziels und drei Einschüsse
		local TINTE, PAPIER = Color3.fromRGB(70, 44, 26), Color3.fromRGB(236, 216, 168)
		wo = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Rotation = -6, ZIndex = z }, k)
		flaeche(0.54, 0.54, 0.76, 0.96, Color3.fromRGB(6, 8, 14), 0, 0.03, 0, 0.5)
		verlauf(flaeche(0.5, 0.5, 0.76, 0.96, PAPIER, 1, 0.03), PAPIER, Color3.fromRGB(188, 150, 94), 65)
		flaeche(0.5, 0.15, 0.5, 0.1, TINTE, 2, 0.15)
		schaedel(0.5, 0.49, 0.5, 2, Color3.fromRGB(150, 112, 74), Color3.fromRGB(122, 86, 54), TINTE, Color3.fromRGB(38, 22, 14), W.AKZENT)
		flaeche(0.5, 0.82, 0.54, 0.07, TINTE, 2, 0.2)
		flaeche(0.5, 0.91, 0.34, 0.045, TINTE, 2, 0.2)
		for _, e in { { 0.78, 0.26, 0.11 }, { 0.22, 0.66, 0.1 }, { 0.8, 0.7, 0.085 } } do
			flaeche(e[1], e[2], e[3] * 1.7, e[3] * 1.7, Color3.fromRGB(150, 112, 66), 3, 1, 0, 0.35)
			flaeche(e[1], e[2], e[3], e[3], Color3.fromRGB(12, 10, 14), 4, 1)
		end
		verlauf(flaeche(0.5, 0.045, 0.1, 0.1, W.WEISS, 5, 1), Color3.fromRGB(240, 246, 255), Color3.fromRGB(90, 100, 124), 60)
	elseif art == "tok" then
		-- Erkennungsmarke aus grünem Blech an der Kugelkette
		local HELL, MITTE, TIEF = Color3.fromRGB(196, 255, 182), W.GRUEN, Color3.fromRGB(24, 104, 52)
		for i, e in { { 0.62, 0.1 }, { 0.72, 0.045 }, { 0.83, 0.03 }, { 0.93, 0.06 } } do flaeche(e[1], e[2], 0.075, 0.075, if i % 2 == 0 then Color3.fromRGB(214, 224, 240) else Color3.fromRGB(140, 150, 172), 0, 1) end
		wo = neu("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), Rotation = 8, ZIndex = z }, k)
		flaeche(0.5, 0.55, 0.74, 0.9, TIEF, 0, 0.3)
		verlauf(flaeche(0.5, 0.53, 0.7, 0.86, MITTE, 1, 0.3), HELL, MITTE, 60)
		flaeche(0.5, 0.54, 0.58, 0.74, TIEF, 2, 0.26, 0, 0.55)
		verlauf(flaeche(0.5, 0.55, 0.55, 0.71, MITTE, 2, 0.25), MITTE, HELL, 60)
		flaeche(0.5, 0.17, 0.1, 0.1, Color3.fromRGB(16, 40, 24), 3, 1)
		schaedel(0.5, 0.58, 0.46, 3, HELL, MITTE, TIEF, Color3.fromRGB(10, 44, 22), W.WEISS)
	elseif art == "gem" then
		-- Geschliffenes Juwel, schräg von oben gesehen: Tafel, Krone aus acht Flächen, darunter der Kegel aus Schliff-Flächen, die in der Spitze
		-- zusammenlaufen. Links Eis, rechts tiefes Blau, unten rechts bricht sich das Licht violett. Kleine Bilder (Preise) bekommen weniger Flächen.
		local s = if eltern:IsA("GuiObject") then eltern.Size else UDim2.fromScale(1, 1)
		local klein = (s.X.Scale == 0 and s.X.Offset * g < 40) or (s.Y.Scale == 0 and s.Y.Offset * g < 40)
		local C = Color3.fromRGB
		-- Dreieck mit drei beliebigen Ecken: an der längsten Seite in zwei rechtwinklige geteilt, jedes ein gedrehter Rahmen mit hartem Verlauf
		local function facette(ax: number, ay: number, bx: number, by: number, cx: number, cy: number, farbe: Color3, oben: number, durch: number?)
			local ab, bc, ca = (bx - ax) ^ 2 + (by - ay) ^ 2, (cx - bx) ^ 2 + (cy - by) ^ 2, (ax - cx) ^ 2 + (ay - cy) ^ 2
			if bc >= ab and bc >= ca then
				ax, ay, bx, by, cx, cy = bx, by, cx, cy, ax, ay
			elseif ca >= ab then
				ax, ay, bx, by, cx, cy = cx, cy, ax, ay, bx, by
			end
			if (bx - ax) * (cy - ay) - (by - ay) * (cx - ax) > 0 then ax, ay, bx, by = bx, by, ax, ay end -- die dritte Ecke liegt „über“ der Seite
			local l = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
			local ux, uy = (bx - ax) / l, (by - ay) / l
			local d = (cx - ax) * ux + (cy - ay) * uy -- Fußpunkt der Höhe
			local hx, hy = cx - (ax + ux * d), cy - (ay + uy * d)
			local h, drehen = math.sqrt(hx * hx + hy * hy), math.deg(math.atan2(uy, ux))
			for seite = 0, 1 do
				local b = if seite == 0 then d else l - d
				if b > 0.004 then
					local m = if seite == 0 then d / 2 else d + b / 2
					local w = math.deg(math.atan2(b, h))
					neu("UIGradient", { Rotation = if seite == 1 then 180 - w else w, Transparency = SCHNITT }, flaeche(ax + ux * m + hx / 2, ay + uy * m + hy / 2, b, h, farbe, oben, nil, drehen, durch))
				end
			end
		end
		local NACHT = C(10, 24, 96)
		if not klein then W.licht(k, { C(120, 220, 255), C(60, 90, 255) }, UDim2.fromScale(0.5, 0.52), UDim2.fromScale(0.98, 0.98), z, 0.5) end
		-- dunkler Umriss, darauf dieselbe Form in Blau: So scheint zwischen den Flächen nie der dunkle Rand durch
		for _, e in { { -0.008, 0.296, 0.347, 0.055, 1.008, NACHT }, { 0.03, 0.3, 0.355, 0.08, 0.965, C(64, 160, 250) } } :: { { any } } do
			local x, y, tx, ty, farbe = e[1], e[2], e[3], e[4], e[6]
			facette(x, y, 1 - x, y, 0.5, e[5], farbe, 0)
			facette(x, y, 1 - tx, ty, tx, ty, farbe, 0)
			facette(x, y, 1 - tx, ty, 1 - x, y, farbe, 0)
		end
		-- Kegel
		facette(0.03, 0.3, 0.23, 0.41, 0.5, 0.965, C(54, 196, 255), 1)
		facette(0.23, 0.41, 0.5, 0.455, 0.5, 0.965, C(150, 238, 255), 1)
		facette(0.5, 0.455, 0.77, 0.41, 0.5, 0.965, C(34, 112, 246), 1)
		facette(0.77, 0.41, 0.97, 0.3, 0.5, 0.965, C(72, 58, 214), 1)
		-- Krone
		facette(0.03, 0.3, 0.355, 0.08, 0.27, 0.19, C(176, 244, 255), 1)
		facette(0.03, 0.3, 0.27, 0.19, 0.23, 0.41, C(98, 218, 255), 1)
		facette(0.27, 0.19, 0.23, 0.41, 0.5, 0.455, C(206, 250, 255), 1)
		facette(0.27, 0.19, 0.73, 0.19, 0.5, 0.455, C(70, 176, 255), 1)
		facette(0.73, 0.19, 0.5, 0.455, 0.77, 0.41, C(28, 122, 246), 1)
		facette(0.73, 0.19, 0.77, 0.41, 0.97, 0.3, C(88, 92, 240), 1)
		facette(0.645, 0.08, 0.73, 0.19, 0.97, 0.3, C(40, 74, 206), 1)
		-- Tafel: die helle Fläche oben
		facette(0.27, 0.19, 0.73, 0.19, 0.355, 0.08, C(236, 254, 255), 2)
		facette(0.355, 0.08, 0.645, 0.08, 0.73, 0.19, C(142, 224, 255), 2)
		if not klein then
			-- Schliff im Inneren: gebrochene Lichter, unten rechts Violett und Rosa
			facette(0.23, 0.41, 0.36, 0.432, 0.4, 0.7, C(226, 253, 255), 3)
			facette(0.36, 0.432, 0.5, 0.455, 0.46, 0.66, C(98, 214, 255), 3)
			facette(0.1, 0.34, 0.23, 0.41, 0.33, 0.62, C(120, 226, 255), 3)
			facette(0.5, 0.455, 0.63, 0.434, 0.57, 0.68, C(88, 170, 255), 3)
			facette(0.63, 0.434, 0.77, 0.41, 0.6, 0.72, C(120, 86, 255), 3)
			facette(0.77, 0.41, 0.88, 0.35, 0.68, 0.62, C(176, 104, 255), 3)
			facette(0.5, 0.965, 0.4, 0.7, 0.5, 0.74, C(60, 206, 255), 3)
			facette(0.5, 0.965, 0.6, 0.72, 0.5, 0.74, C(214, 112, 255), 3)
			facette(0.36, 0.19, 0.64, 0.19, 0.5, 0.31, C(150, 222, 255), 3) -- Stern der Krone
			facette(0.5, 0.455, 0.42, 0.33, 0.58, 0.33, C(44, 140, 250), 3)
			facette(0.42, 0.11, 0.56, 0.11, 0.47, 0.165, C(255, 255, 255), 3) -- Spiegelung in der Tafel
			-- Lichtkanten: Rundiste und Tafelrand
			for _, e in { { 0.03, 0.3, 0.23, 0.41, 0.1 }, { 0.23, 0.41, 0.5, 0.455, 0 }, { 0.5, 0.455, 0.77, 0.41, 0.25 }, { 0.77, 0.41, 0.97, 0.3, 0.45 }, { 0.27, 0.19, 0.73, 0.19, 0.1 } } do
				local dx, dy = e[3] - e[1], e[4] - e[2]
				flaeche((e[1] + e[3]) / 2, (e[2] + e[4]) / 2, math.sqrt(dx * dx + dy * dy), 0.012, C(255, 255, 255), 3, 0.5, math.deg(math.atan2(dy, dx)), e[5])
			end
		end
		-- Glanzlichter
		flaeche(0.17, 0.315, 0.035, 0.13, W.WEISS, 3, 0.5, 52, 0.05)
		if not klein then
			flaeche(0.29, 0.56, 0.026, 0.2, W.WEISS, 3, 0.5, -27, 0.2)
			local funke = W.licht(k, { C(255, 255, 255), C(190, 240, 255) }, UDim2.fromScale(0.3, 0.17), UDim2.fromScale(0.26, 0.26), z + 3, 0)
			-- Nur bei großen Bildern: Das Glanzlicht atmet langsam (macht Roblox selbst, ohne Rechenzeit im Spiel)
			TweenService:Create(funke, TweenInfo.new(1.7, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.fromScale(0.2, 0.2), BackgroundTransparency = 0.45 }):Play()
		end
	elseif art == "schloss" then
		-- schweres Panzerschloss: kantiger Bügel, Stahlkörper mit Nieten, böser Blick, im Schlüsselloch glüht es
		local STAHL, HELL, TIEF, NACHT = Color3.fromRGB(150, 160, 180), Color3.fromRGB(232, 238, 250), Color3.fromRGB(66, 74, 94), Color3.fromRGB(20, 24, 34)
		verlauf(flaeche(0.27, 0.35, 0.13, 0.32, STAHL, 0), HELL, STAHL, 0)
		verlauf(flaeche(0.73, 0.35, 0.13, 0.32, STAHL, 0), STAHL, TIEF, 0)
		verlauf(flaeche(0.5, 0.1, 0.38, 0.13, STAHL, 0), HELL, STAHL, 60)
		verlauf(flaeche(0.307, 0.153, 0.13, 0.22, STAHL, 1, 0.2, 45), HELL, HELL, 0)
		verlauf(flaeche(0.693, 0.153, 0.13, 0.22, STAHL, 1, 0.2, -45), STAHL, TIEF, 0)
		flaeche(0.5, 0.7, 0.9, 0.6, NACHT, 1, 0.16)
		verlauf(flaeche(0.5, 0.685, 0.84, 0.54, STAHL, 2, 0.14), HELL, TIEF, 70)
		flaeche(0.5, 0.45, 0.7, 0.035, W.WEISS, 3, 0.5, 0, 0.1)
		for _, n in { { 0.16, 0.5 }, { 0.84, 0.5 }, { 0.16, 0.88 }, { 0.84, 0.88 } } do flaeche(n[1], n[2], 0.075, 0.075, TIEF, 3, 1) end
		for _, s in { -1, 1 } do flaeche(0.5 + s * 0.2, 0.6, 0.25, 0.11, NACHT, 3, 0.3, 20 * s * -1) end
		flaeche(0.5, 0.74, 0.19, 0.19, NACHT, 3, 1)
		flaeche(0.5, 0.85, 0.1, 0.18, NACHT, 3, 0.3)
		flaeche(0.5, 0.74, 0.1, 0.1, W.AKZENT, 4, 1)
	elseif art == "paket" then
		-- Panzerkiste mit leuchtendem Spalt unter dem Deckel
		local HELL, TIEF = Color3.fromRGB(112, 124, 150), Color3.fromRGB(38, 44, 62)
		flaeche(0.5, 0.5, 0.9, 0.2, W.AKZENT, 0, 0.3, 0, 0.35)
		verlauf(flaeche(0.5, 0.7, 0.86, 0.46, HELL, 1, 0.08), HELL, TIEF, 90)
		verlauf(flaeche(0.5, 0.27, 0.96, 0.3, HELL, 2, 0.16, -5), Color3.fromRGB(190, 202, 226), TIEF, 90)
		flaeche(0.5, 0.45, 0.84, 0.1, Color3.fromRGB(255, 96, 34), 1, 0.3) -- Glut im Spalt, davor die Zähne des Deckels
		for i = 0, 4 do flaeche(0.18 + i * 0.16, 0.44, 0.1, 0.1, W.WEISS, 1, 0.05, 45) end
		for _, x in { 0.24, 0.76 } do
			flaeche(x, 0.71, 0.1, 0.46, W.AKZENT, 2, 0.1)
			flaeche(x, 0.27 - (x - 0.5) * 0.09, 0.1, 0.3, W.AKZENT, 3, 0.1, -5)
			flaeche(0.5 + (x - 0.5) * 0.44, 0.27 - (x - 0.5) * 0.04, 0.15, 0.09, Color3.fromRGB(255, 176, 40), 3, 0.3, if x < 0.5 then 15 else -25) -- Augen
		end
		verlauf(flaeche(0.5, 0.56, 0.2, 0.22, GOLD, 3, 0.2), GOLD_HELL, GOLD_TIEF, 70)
		flaeche(0.5, 0.56, 0.06, 0.1, Color3.fromRGB(60, 30, 4), 4, 0.4)
	else
		flaeche(0.5, 0.54, 0.98, 0.98, GOLD_TIEF, 0, 1) -- dicker Rand, kräftig orange
		verlauf(flaeche(0.5, 0.48, 0.96, 0.96, GOLD, 0, 1), GOLD_HELL, GOLD, 60)
		flaeche(0.5, 0.48, 0.8, 0.8, GOLD_TIEF, 1, 1, nil, 0.1)
		verlauf(flaeche(0.5, 0.495, 0.74, 0.74, GOLD, 1, 1), GOLD, GOLD_HELL, 60)
		-- eingeprägter Schädel: erst die helle Kante unten rechts, dann die tiefe Form, böse Augen, Nase, Zähne
		local DUNKEL = Color3.fromRGB(150, 44, 0)
		flaeche(0.515, 0.455, 0.54, 0.42, GOLD_HELL, 2, 0.5)
		flaeche(0.5, 0.44, 0.54, 0.42, DUNKEL, 2, 0.5)
		flaeche(0.512, 0.685, 0.32, 0.2, GOLD_HELL, 2, 0.2)
		flaeche(0.5, 0.67, 0.32, 0.2, DUNKEL, 2, 0.2)
		for _, s in { -1, 1 } do
			flaeche(0.5 + s * 0.125, 0.47, 0.18, 0.13, GOLD_HELL, 3, 0.35, -20 * s)
			flaeche(0.5 + s * 0.055, 0.69, 0.035, 0.13, GOLD_HELL, 3, 0.4)
		end
		flaeche(0.5, 0.58, 0.06, 0.07, GOLD_HELL, 3, 0.3)
		flaeche(0.23, 0.2, 0.24, 0.075, W.WEISS, 2, 0.5, -44, 0.1) -- Glanz am Rand
		flaeche(0.36, 0.1, 0.07, 0.055, W.WEISS, 2, 0.5, -22, 0.2)
	end
	return k
end
-- Kontrolllampe: leuchtet, wo etwas erledigt, angelegt oder gewählt ist (Fassung aus Stahl, gewölbtes Glas, Schein ringsum)
function W.lampe(eltern: Instance, pos: UDim2, seite: number, farbe: Color3, z: number): any
	local k = neu("Frame", { Name = "Lampe", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(seite, seite), ZIndex = z }, eltern)
	W.kreis(k)
	neu("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(210, 220, 238), Color3.fromRGB(58, 66, 86)), Rotation = 60 }, k)
	W.strich(k, farbe, 2.5, 0.55)
	local glas = neu("Frame", { Name = "Glas", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.74), ZIndex = z + 1 }, k)
	W.kreis(glas)
	neu("UIGradient", { Color = ColorSequence.new(farbe:Lerp(Color3.new(1, 1, 1), 0.45), farbe:Lerp(Color3.new(0, 0, 0), 0.25)), Rotation = 70 }, glas)
	local schein = neu("Frame", { BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.15, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.36, 0.28), Size = UDim2.fromScale(0.34, 0.2), Rotation = -28, ZIndex = z + 2 }, glas)
	W.kreis(schein)
	return k
end
-- Balken; gibt den Kasten und die Füllung zurück
function W.balken(eltern: Instance, pos: UDim2, groesse: UDim2, anteil: number, farbe: Color3, z: number?): (any, any)
	local k = neu("Frame", { BackgroundColor3 = W.WEISS, BackgroundTransparency = 0.86, BorderSizePixel = 0, Position = pos, Size = groesse, ZIndex = z or 12 }, eltern)
	W.kreis(k)
	local f = neu("Frame", { Name = "Fuellung", BackgroundColor3 = farbe, BorderSizePixel = 0, Size = UDim2.fromScale(math.clamp(anteil, 0, 1), 1), ZIndex = (z or 12) + 1 }, k)
	W.kreis(f)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(160, 168, 184)) }, f) -- Glanz: oben hell
	return k, f
end
function W.tween(i: Instance, sek: number, ziel: { [string]: any }, stil: Enum.EasingStyle?, richtung: Enum.EasingDirection?)
	TweenService:Create(i, TweenInfo.new(sek, stil or Enum.EasingStyle.Quad, richtung or Enum.EasingDirection.Out), ziel):Play()
end
-- Springt herein (von klein auf volle Größe, leicht überschwingend)
function W.plopp(i: Instance, sek: number?, von: number?): any
	local s = neu("UIScale", { Scale = von or 0.2 }, i)
	W.tween(s, sek or 0.3, { Scale = 1 }, Enum.EasingStyle.Back)
	return s
end
-- Ruhiges Pulsieren für Marken: „hier liegt etwas für dich“
function W.puls(i: Instance)
	local s = neu("UIScale", { Name = "Puls", Scale = 1 }, i)
	TweenService:Create(s, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Scale = 1.22 }):Play()
end
-- Seltenheit auf den ersten Blick (Wunsch von Kaliber96): Kacheln mit Skins und Hüten tragen ihre Farbe – kräftiger Grund, Rand und ein Schild mit
-- dem Wort darauf (das Wort hilft allen, die Farben schlecht unterscheiden). "m" = Mythisch: über Legendär, bisher nur Auren.
-- "p" = Prestige: nur als Belohnung, deshalb eine eigene Farbe.
W.SELTEN = { "c", "u", "r", "e", "l", "m", "p" }
local MYTHISCH, PRESTIGE = Color3.fromRGB(255, 32, 54), Color3.fromRGB(255, 112, 200)
local LADEN = Color3.fromRGB(64, 214, 190) -- "k" = gibt es nur im Laden gegen Robux: keine Seltenheit, darum eine eigene Farbe
function W.seltenFarbe(s: string?): Color3
	if s == "m" then return MYTHISCH elseif s == "p" then return PRESTIGE elseif s == "k" then return LADEN end
	local e = s and PD.SELTEN[s]
	return if e then Bau.farbe(e.farbe) else W.GRAU
end
function W.seltenName(s: string?): string
	if s == "m" then return "Mythisch" elseif s == "p" then return "Prestige" elseif s == "k" then return "Laden" end
	local e = s and PD.SELTEN[s]
	return if e then e.n else "Start"
end
-- Grund einer Kachel: hinter dem Bild am kräftigsten, unter der Schrift dunkel, damit Name und Preis lesbar bleiben
-- (quer = das Bild steht links, die Schrift rechts daneben)
function W.seltenGrund(f: any, s: string?, quer: boolean?)
	local farbe = W.seltenFarbe(s)
	f.BackgroundColor3, f.BackgroundTransparency = Color3.new(1, 1, 1), 0.16
	neu("UIGradient", { Name = "SeltenGrund", Rotation = if quer then 0 else 90, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, farbe:Lerp(W.BG, if quer then 0.35 else 0.55)), ColorSequenceKeypoint.new(if quer then 0.25 else 0.5, farbe:Lerp(W.BG, 0.2)),
		ColorSequenceKeypoint.new(if quer then 0.5 else 0.62, farbe:Lerp(W.BG, 0.62)), ColorSequenceKeypoint.new(1, farbe:Lerp(W.BG, 0.8)) }) }, f)
end
function W.seltenSchild(eltern: Instance, s: string?, pos: UDim2, groesse: UDim2, gross: number, z: number): any
	local l = W.text(eltern, W.seltenName(s), pos, groesse, gross, if s == "m" then W.WEISS else W.BG, z)
	l.Name = "Seltenheit"
	l.BackgroundTransparency = 0
	l.BackgroundColor3 = W.seltenFarbe(s)
	l.BorderSizePixel = 0
	W.rund(l, 5)
	return l
end
-- Nur „Mythisch“: Ein helles Licht läuft im Rand rundherum. Das macht Roblox selbst (TweenService), es kostet keine Rechenzeit im Spiel. an = false nimmt es weg.
function W.laufrand(rand: any, an: boolean)
	local da = rand:FindFirstChild("Lauf")
	if an then rand.Color = Color3.new(1, 1, 1) end -- die Farbe kommt aus dem Verlauf
	if an == (da ~= nil) then return end
	if da then
		da:Destroy()
		return
	end
	local hell, dunkel = Color3.fromRGB(255, 226, 214), Color3.fromRGB(150, 0, 26)
	local g = neu("UIGradient", { Name = "Lauf", Rotation = 0, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, dunkel), ColorSequenceKeypoint.new(0.36, MYTHISCH), ColorSequenceKeypoint.new(0.5, hell), ColorSequenceKeypoint.new(0.64, MYTHISCH), ColorSequenceKeypoint.new(1, dunkel) }) }, rand)
	TweenService:Create(g, TweenInfo.new(2.6, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
end
-- … und alle paar Sekunden zieht ein Lichtstreif schräg über die Fläche
function W.glanz(f: any, z: number)
	local s = neu("Frame", { Name = "Glanz", BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = z }, f)
	W.rund(s, 8)
	local g = neu("UIGradient", { Rotation = 24, Offset = Vector2.new(-1.4, 0), Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.62), NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1) }) }, s)
	TweenService:Create(g, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, false, 2.4), { Offset = Vector2.new(1.4, 0) }):Play()
end

-- ---------- Licht und gezeichnete Schüsse (Auren und Schussfarben im Menü) ----------
local HELL = Color3.new(1, 1, 1)
local function stufen(...: number): NumberSequence
	local a, k = { ... }, {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
-- Farbverlauf aus beliebig vielen Farben, von = welche zuerst kommt (so läuft der Regenbogen)
function W.farbreihe(farben: { Color3 }, von: number?): ColorSequence
	local n = #farben
	if n < 2 then return ColorSequence.new(farben[1] or W.WEISS) end
	local k = {}
	for i = 1, n do table.insert(k, ColorSequenceKeypoint.new((i - 1) / (n - 1), farben[(i + (von or 0) - 1) % n + 1])) end
	return ColorSequence.new(k)
end
-- Weicher Lichtfleck: in der Mitte farbig, zum Rand hin unsichtbar. Das Licht endet schon bei 70 % des Rahmens (darum ist er 1,4-mal so groß wie
-- der Fleck): So sieht man nie eine Kante, auch wenn der runde Verlauf bei länglichen Rahmen anders gemessen wird.
W.LICHT = 1.4
function W.licht(eltern: Instance, farben: { Color3 }, pos: UDim2, groesse: UDim2, z: number, durch: number?): any
	local k = W.LICHT
	local f = neu("Frame", { Name = "Schein", BackgroundColor3 = HELL, BackgroundTransparency = durch or 0.2, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos,
		Size = UDim2.new(groesse.X.Scale * k, groesse.X.Offset * k, groesse.Y.Scale * k, groesse.Y.Offset * k), ZIndex = z }, eltern)
	W.kreis(f)
	local g = neu("UIGradient", { Color = W.farbreihe(farben), Transparency = stufen(0, 0, 0.25, 0.3, 0.5, 0.78, 0.7, 1, 1, 1) }, f)
	-- Den runden Verlauf gibt es erst seit 2026: Fehlt er, wird der Fleck nur oben und unten weich
	if not pcall(function() (g :: any).Type = (Enum :: any).GradientType.Radial end) then
		g.Rotation = 90
		g.Transparency = stufen(0, 1, 0.5, 0.25, 1, 1)
	end
	return f
end

-- Ein Schuss als Bild: leuchtender Strich mit weichem Schein in den Farben aus Zier.luau, die Spitze rechts. In den Kacheln steht er still;
-- in der Vorschau (gross) lässt takt(Sekunden) ihn alle 0,9 s von links nach rechts sausen und beim Einschlag aufblitzen.
export type SchussBild = { rahmen: any, takt: (number) -> () }
W.SCHUSS_TAKT = 0.9
local SCHWEIF = stufen(0, 1, 0.3, 0.6, 0.75, 0.08, 1, 0)
local SCHWEIF_VOLL = stufen(0, 1, 0.12, 0.3, 0.35, 0.05, 1, 0) -- Regenbogen: Auch hinten sollen die Farben kräftig sein
local LAGEN = { { 5.6, 0.86 }, { 3.4, 0.7 }, { 1.9, 0.38 }, { 0.8, 0 } } -- Dicke (mal Strichdicke) und Durchsichtigkeit, von außen nach innen
local ZACKEN = { { 0, 0.5 }, { 0.21, 0.24 }, { 0.27, 0.66 }, { 0.5, 0.2 }, { 0.57, 0.86 }, { 0.84, 0.3 }, { 1, 0.5 }, { 0.27, 0.66 }, { 0.4, 1.04 }, { 0.5, 0.2 }, { 0.68, -0.06 } } -- die letzten vier: zwei Seitenäste
function W.schuss(eltern: Instance, farben: { Color3 }, art: string?, z: number, gross: boolean?): SchussBild
	local c1 = farben[1]
	local c2 = farben[2] or c1
	-- am Handy sind die Kacheln nur rund 90 px breit: kürzerer Strich, sonst stieße die Spitze an den Rand
	local kam = workspace.CurrentCamera
	local eng = kam ~= nil and kam.ViewportSize ~= nil and kam.ViewportSize.X < 900
	local dick, lang = if gross then 11 else 6, if gross then 118 elseif eng then 54 else 76
	if art == "komet" then lang *= 1.12 end
	local stark = if art == "schein" or art == "plasma" or art == "dunkel" or art == "niete" or art == "stachel" or art == "warnlicht" then 1.5 else 1.1
	local schweif = if art == "regenbogen" then SCHWEIF_VOLL else SCHWEIF
	local feld = neu("Frame", { Name = "Schuss", BackgroundColor3 = Color3.fromRGB(9, 12, 21), BackgroundTransparency = 0.08, BorderSizePixel = 0, ClipsDescendants = true, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -10, 1, -10), ZIndex = z }, eltern)
	W.rund(feld, if gross then 10 else 6)
	if gross then
		neu("UISizeConstraint", { MaxSize = Vector2.new(900, 230) }, feld) -- hohes Bild: ein liegendes Feld in der Mitte statt viel leerem Schwarz
		W.licht(feld, if art == "dunkel" then { c2 } else farben, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(1.5, 1.7), z, 0.84).Name = "Grundlicht"
	end
	local verlaeufe: { any } = {} -- wechseln die Farbe (Regenbogen, eine Farbe je Kugel)
	local funken: { any } = {}
	local kernFarbe: any, spitzenFarbe: any = nil, nil -- heller Kern und Leuchten an der Spitze: wechseln mit der Kugel die Farbe
	-- ein Strich, der an seinem rechten Ende sitzt
	local function strich(x: number, y: number, laenge: number, farbe: ColorSequence, spitze: Color3, kern: Color3?): any
		local s = neu("Frame", { Name = "Strich", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(x, laenge / 2, y, 0), Size = UDim2.fromOffset(laenge, dick * 5), ZIndex = z + 1 }, feld)
		if art == "zacken" then
			-- Blitz: kurze Stücke von Knick zu Knick, erst der breite Schein, dann der helle Kern
			for lage = 1, 2 do
				for i = 2, #ZACKEN do
					if i == 8 or i == 10 then continue end -- hier beginnt ein Seitenast
					local a, b = ZACKEN[i - 1], ZACKEN[i]
					local voll = if i < 8 then b[1] else 0.12 -- vorn dick, hinten und in den Ästen dünn
					local dx, dy = (b[1] - a[1]) * laenge, (b[2] - a[2]) * dick * 4
					local st = neu("Frame", { Name = if lage == 1 then "Zackenschein" else "Zacke", BackgroundColor3 = if lage == 1 then c2 else c1, BackgroundTransparency = if lage == 1 then 0.62 else 0, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(0, (a[1] + b[1]) / 2 * laenge, 0.5, ((a[2] + b[2]) / 2 - 0.5) * dick * 4), Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy) + 2, if lage == 1 then dick * (0.6 + voll * 1.3) else math.max(1.5, dick * (0.16 + voll * 0.5))), Rotation = math.deg(math.atan2(dy, dx)), ZIndex = z + lage }, s)
					W.kreis(st)
				end
			end
			return s
		end
		if art == "helix" or art == "perlen" then
			-- zwei Bänder, die sich umeinander winden, oder eine Kette aus Perlen; vorn hell, hinten blasser
			local n = if art == "perlen" then 5 elseif gross then 26 else 18
			for i = n, 1, -1 do
				for band = 0, if art == "perlen" then 0 else 1 do
					local k = (i - 0.5) / n
					local g = if art == "perlen" then dick * (2.3 - 1.3 * k) else dick * (0.95 - 0.45 * k)
					local f = if art == "perlen" then farben[(i - 1) % #farben + 1] elseif band == 0 then c1 else c2
					local w = k * math.pi * 3.4 + band * math.pi
					local hoch = if art == "perlen" then 0 else math.sin(w) * dick * 1.35 * math.min(1, k * 5, (1 - k) * 5)
					local vorne = art == "perlen" or math.cos(w) > 0 -- das hintere Band liegt im Schatten des vorderen
					local ort = UDim2.new(1 - k, 0, 0.5, hoch)
					if art == "perlen" or i % 3 == 0 then W.licht(s, { f }, ort, UDim2.fromOffset(g * 2.6, g * 2.6), z + 1, if art == "perlen" then 0.35 + 0.35 * k else 0.62 + 0.3 * k) end
					W.kreis(neu("Frame", { Name = if art == "perlen" then "Perle" else "Band", BackgroundColor3 = if art == "perlen" then f:Lerp(HELL, 0.5) elseif vorne then f:Lerp(HELL, 0.3) else f:Lerp(Color3.new(0, 0, 0), 0.35), BackgroundTransparency = 0.55 * k * k, BorderSizePixel = 0,
						AnchorPoint = Vector2.new(0.5, 0.5), Position = ort, Size = if art == "perlen" then UDim2.fromOffset(g, g) else UDim2.new(1 / n, dick * 0.7, 0, g), Rotation = if art == "perlen" then 0 else math.deg(math.atan2(-math.cos(w) * dick * 1.35 * 3.4 * math.pi, laenge)), ZIndex = z + (if vorne then 3 else 2) }, s))
				end
			end
			return s
		end
		for i, l in LAGEN do
			local f = neu("Frame", { Name = "Lage" .. i, BackgroundColor3 = HELL, BackgroundTransparency = math.max(0, 1 - (1 - l[2]) * stark), BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, dick * l[1] * 0.35, 0.5, 0),
				Size = UDim2.new(1, 0, 0, dick * l[1]), ZIndex = z + 1 }, s)
			W.kreis(f)
			local g = neu("UIGradient", { Color = if i == #LAGEN and kern then ColorSequence.new(kern) else farbe, Transparency = schweif }, f)
			if i == #LAGEN and kern then kernFarbe = g else table.insert(verlaeufe, g) end
			if i == #LAGEN and art == "dunkel" then neu("UIGradient", { Transparency = schweif }, W.strich(f, c2, if gross then 2 else 1.5, 0)) end
		end
		spitzenFarbe = W.licht(s, { spitze }, UDim2.new(1, -dick * 0.3, 0.5, 0), UDim2.fromOffset(dick * 4.4, dick * 4.4), z + 1, 0.35):FindFirstChildOfClass("UIGradient")
		return s
	end
	local function hell(c: Color3): Color3 return c:Lerp(HELL, 0.72) end
	local kopf: any = nil
	local lauf: any = nil -- „warnlicht“: der helle Abschnitt
	if art == "wechsel" and not gross then
		-- mehrere kurze Kugeln hintereinander, jede in ihrer Farbe
		local ORT = { { 0.3, 0.24 }, { 0.68, 0.36 }, { 0.36, 0.52 }, { 0.72, 0.66 }, { 0.34, 0.8 } }
		dick = 4.5
		for i = 1, math.max(3, math.min(#farben, #ORT)) do
			local c = farben[(i - 1) % #farben + 1]
			strich(ORT[i][1], ORT[i][2], 34, ColorSequence.new(c), c, hell(c))
		end
	else
		local reihe = if art == "wechsel" or #farben < 2 or art == "zacken" or art == "helix" or art == "perlen" then ColorSequence.new(c1)
			elseif art == "dunkel" then ColorSequence.new(c2)
			elseif art == "regenbogen" then W.farbreihe(farben)
			elseif art == "funken" or art == "nach" or art == "spritzer" or art == "niete" then ColorSequence.new(c1)
			else ColorSequence.new(c2, c1) -- hinten die zweite, vorn die erste Farbe
		-- „nach“: Die Spur bleibt stehen – zwei blasse Striche dahinter
		if art == "nach" and not gross then
			for i = 1, 2 do
				local s = strich(0.5 - i * 0.06, 0.5 + (i - 1.5) * 0.42, lang * 0.8, reihe, c1, nil)
				for _, f in s:GetChildren() do f.BackgroundTransparency = 0.5 + 0.5 * f.BackgroundTransparency end
			end
		end
		kopf = strich(0.5, 0.5, lang, reihe, if art == "dunkel" then c2 else c1, if art == "dunkel" then c1 elseif art == "regenbogen" then nil else hell(c1))
		if art == "warnlicht" then
			-- der helle Abschnitt, der durch den Strich läuft; in der Kachel steht er in der Mitte
			for i, x in if gross then { 0.6 } else { 0.42, 0.72 } do
				local p = neu("Frame", { Name = "Lauflicht", BackgroundColor3 = if gross then hell(c2) else c2, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, 0.5), Size = UDim2.fromOffset(lang * 0.2, dick * 1.7), BackgroundTransparency = 0.1, ZIndex = z + 2 }, kopf)
				W.kreis(p)
				if i == 1 then lauf = p end
			end
		end
		if art == "funken" or art == "komet" or art == "plasma" then
			for i = 1, if gross then 9 else 7 do
				local g = (if gross then 5 else 3) + i % 3
				local p = neu("Frame", { Name = "Funke", BackgroundColor3 = if i % 2 == 0 then c2 else hell(c1), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.06 + 0.1 * i, 0, 0.5 + 0.44 * math.sin(i * 2.3), 0),
					Size = UDim2.fromOffset(g, g), BackgroundTransparency = 0.12 + 0.05 * i, ZIndex = z + 2 }, kopf)
				W.kreis(p)
				table.insert(funken, p)
			end
		end
	end
	-- Laden: runde Dinge am Schuss, jedes mit hellem Rand links oben, damit es rund aussieht
	local kleckse: { any } = {}
	local function kugel(eltern2: Instance, x: number, y: number, g: number, dunkel: Color3, licht: Color3, name: string): any
		local p = neu("Frame", { Name = name, BackgroundColor3 = HELL, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y), Size = UDim2.fromOffset(g, g), ZIndex = z + 2 }, eltern2)
		W.kreis(p)
		neu("UIGradient", { Color = ColorSequence.new(licht, dunkel), Rotation = 60 }, p)
		return p
	end
	if art == "spritzer" and kopf then
		-- dicker Farbtropfen vorn, weiße Tropfen taumeln hinterher
		kugel(kopf, 0.95, 0.5, dick * 2.1, c1, hell(c1), "Farbtropfen")
		for i = 1, if gross then 7 else 5 do
			local g = dick * (1.05 - 0.09 * i)
			local p = kugel(kopf, 0.86 - 0.14 * i, 0.5 + 0.36 * math.sin(i * 2.3), g, c2:Lerp(c1, 0.35), HELL, "Funke")
			p.Size = UDim2.fromOffset(g * 1.5, g)
			table.insert(funken, p)
		end
	elseif art == "niete" and kopf then
		-- gewölbter Nietenkopf quer zur Flugrichtung, Schaft, drei Perlen im Schlepp
		local DUNKEL = c1:Lerp(Color3.fromRGB(120, 64, 0), 0.55)
		for i = 1, 3 do kugel(kopf, 0.74 - 0.2 * i, 0.5, dick * (1.5 - 0.22 * i), DUNKEL, c2, "Perle") end
		local schaft = kugel(kopf, 0.86, 0.5, dick, DUNKEL, c2, "Schaft")
		schaft.Size = UDim2.fromOffset(dick * 2.6, dick * 1.05)
		local pilz = kugel(kopf, 1, 0.5, dick, DUNKEL, c2, "Nietenkopf")
		pilz.Size = UDim2.fromOffset(dick * 1.5, dick * 2.5)
		pilz.AnchorPoint = Vector2.new(0.7, 0.5)
	elseif art == "stachel" and kopf then
		-- langer Stachel mit dicker Wurzel, Tropfen hängen darunter und werden nach hinten kleiner
		local DUNKEL = c2:Lerp(Color3.fromRGB(10, 40, 10), 0.35)
		local spitze = kugel(kopf, 1.06, 0.5, dick, c1, hell(c1), "Stachel")
		spitze.Size, spitze.AnchorPoint = UDim2.fromOffset(dick * 4.4, dick * 0.8), Vector2.new(1, 0.5)
		local wurzel = kugel(kopf, 0.72, 0.5, dick, DUNKEL, c1, "Wurzel")
		wurzel.Size = UDim2.fromOffset(dick * 2.2, dick * 1.9)
		for i = 1, if gross then 4 else 3 do
			local g = dick * (1.15 - 0.16 * i)
			local p = kugel(kopf, 0.64 - 0.15 * i, 0.5, g, c2, hell(c1), "Funke")
			p.Size, p.Position = UDim2.fromOffset(g * 0.85, g * 1.3), UDim2.new(0.64 - 0.15 * i, 0, 0.5, dick * (0.7 + 0.45 * i))
		end
	end
	if not gross then return { rahmen = feld, takt = function() end } end

	-- Vorschau: links die Mündung, rechts eine Panzerplatte mit Blechschädel als Ziel
	local muendung = neu("Frame", { Name = "Muendung", BackgroundColor3 = Color3.fromRGB(92, 102, 124), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -6, 0.5, 0), Size = UDim2.fromOffset(34, 26), ZIndex = z + 3 }, feld)
	W.rund(muendung, 6)
	W.rund(neu("Frame", { BackgroundColor3 = Color3.fromRGB(52, 60, 78), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Size = UDim2.fromOffset(12, 34), ZIndex = z + 3 }, muendung), 4)
	local scheibe = neu("Frame", { Name = "Scheibe", BackgroundColor3 = Color3.fromRGB(36, 43, 60), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -34, 0.5, 0), Size = UDim2.fromOffset(50, 60), ZIndex = z }, feld)
	W.rund(scheibe, 9)
	local rand = W.strich(scheibe, W.GRAU, 2, 0.45)
	W.wert(scheibe, "schaedel", z, 0.9, W.GRAU)
	local auf = W.licht(feld, { c1 }, UDim2.new(0, 34, 0.5, 0), UDim2.fromOffset(64, 64), z + 2, 1)
	auf.Name = "Muendungslicht"
	local blitz = W.licht(feld, { if art == "dunkel" then c2 else hell(c1), if art == "dunkel" then c2 else c1 }, UDim2.new(1, -34, 0.5, 0), UDim2.fromOffset(60, 60), z + 4, 1)
	blitz.Name = "Einschlag"
	local ring = neu("Frame", { Name = "Druckring", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -34, 0.5, 0), Size = UDim2.fromOffset(20, 20), ZIndex = z + 4 }, feld)
	W.kreis(ring)
	local ringRand = W.strich(ring, if art == "dunkel" then c2 else hell(c1), 3, 1)
	local spur = neu("Frame", { Name = "Spur", BackgroundColor3 = c1, BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 38, 0.5, 0), Size = UDim2.new(1, -72, 0, 5), ZIndex = z }, feld)
	W.kreis(spur)
	if art == "spritzer" or art == "niete" or art == "stachel" then -- beim Einschlag fliegen Kleckse oder Späne vom Ziel weg
		for i = 1, 8 do
			local k = kugel(feld, 0.5, 0.5, 7 + (i * 5) % 9, if art == "niete" then c1 else (if i % 2 == 0 then c2:Lerp(c1, 0.35) else c1), if i % 2 == 0 then HELL else hell(c1), "Klecks")
			k.BackgroundTransparency = 1
			k.ZIndex = z + 5
			table.insert(kleckse, k)
		end
	end
	local letzte, farbNr = -1, -1
	local FLUG = 0.55 -- Anteil des Takts, in dem die Kugel fliegt
	return { rahmen = feld, takt = function(t: number)
		local u = t / W.SCHUSS_TAKT
		local nr = math.floor(u)
		u -= nr
		if art == "wechsel" and nr ~= letzte then
			-- jede Kugel die nächste Farbe
			local c = farben[nr % #farben + 1]
			for _, g in verlaeufe do g.Color = ColorSequence.new(c) end
			if kernFarbe then kernFarbe.Color = ColorSequence.new(hell(c)) end
			if spitzenFarbe then spitzenFarbe.Color = ColorSequence.new(c) end
			ringRand.Color = hell(c)
			for _, x in { auf, blitz } do x:FindFirstChildOfClass("UIGradient").Color = ColorSequence.new(hell(c), c) end
		elseif art == "regenbogen" then
			local n = math.floor(t * 14)
			if n ~= farbNr then
				farbNr = n
				local r = W.farbreihe(farben, n)
				for _, g in verlaeufe do g.Color = r end
				if spitzenFarbe then spitzenFarbe.Color = ColorSequence.new(farben[(n - 1) % #farben + 1]) end -- die vorderste Farbe
			end
		end
		letzte = nr
		local k = u / FLUG
		kopf.Visible = k < 1
		if k < 1 then
			kopf.Position = UDim2.new(k, 38 - 72 * k, 0.5, 0)
			if art ~= "zacken" and art ~= "helix" and art ~= "perlen" then kopf.Size = UDim2.fromOffset(lang * math.clamp(k * 3, 0.12, 1), dick * 5) end -- wächst aus der Mündung heraus (der Blitz kommt hinter ihr hervor)
			if lauf then lauf.Position = UDim2.fromScale(0.2 + 0.72 * (t * 3.2 % 1), 0.5) end
			for i, p in funken do p.Position = UDim2.new(0.06 + 0.1 * i, 0, 0.5 + 0.44 * math.sin(t * 17 + i * 2.3), 0) end
		end
		auf.BackgroundTransparency = math.clamp(0.1 + k * 4, 0, 1)
		local e = math.clamp((u - FLUG) / (1 - FLUG), 0, 1) -- 0 = Einschlag, 1 = verglüht
		blitz.BackgroundTransparency = if k < 1 then 1 else 0.02 + 0.98 * e
		local g = 84 + 60 * math.sqrt(e)
		blitz.Size = UDim2.fromOffset(g * W.LICHT, g * W.LICHT)
		ringRand.Transparency = if k < 1 then 1 else 0.1 + 0.9 * e
		ring.Size = UDim2.fromOffset(24 + 110 * math.sqrt(e), 24 + 110 * math.sqrt(e))
		rand.Transparency = if k < 1 then 0.45 else 0.45 * e
		for i, p in kleckse do
			local w = math.pi * (0.62 + 0.76 * (i - 0.5) / #kleckse) -- nach links weg, dann zieht die Schwere sie herunter
			local weit = 70 + (i * 37) % 60
			p.Position = UDim2.new(1, -34 + math.cos(w) * weit * math.sqrt(e), 0.5, -math.sin(w * 2) * weit * 0.55 * math.sqrt(e) + 70 * e * e)
			p.BackgroundTransparency = if k < 1 then 1 else math.clamp(e * 1.6 - 0.6, 0, 1)
		end
		-- „Geisterlicht“: Die Spur bleibt nach dem Schuss kurz stehen
		spur.BackgroundTransparency = if art ~= "nach" then 1 elseif k < 1 then 1 - 0.55 * k else 0.45 + 0.55 * e
	end }
end

-- Strahlenkranz: dreht sich langsam hinter Kiste, Gewinn oder Level-Zahl
function W.strahlen(eltern: Instance, pos: UDim2, farbe: Color3, laenge: number, z: number, durch: number?): (any, { any })
	local kranz = neu("Frame", { Name = "Strahlen", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = pos, Size = UDim2.fromOffset(2, 2), ZIndex = z }, eltern)
	local l: { any } = {}
	local n = if Leistung.stufe <= 1 then 5 else 9
	for i = 0, n - 1 do
		local s = neu("Frame", { BackgroundColor3 = farbe, BackgroundTransparency = durch or 0.82, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(if i % 2 == 0 then 30 else 14, laenge), Rotation = i * 180 / n, ZIndex = z }, kranz)
		neu("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }), Rotation = 90 }, s)
		table.insert(l, s)
	end
	TweenService:Create(kranz, TweenInfo.new(24, Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1), { Rotation = 360 }):Play()
	return kranz, l
end

-- Konfetti: Stücke fliegen aus einem Punkt heraus und fallen. Nur Tweens (keine Arbeit je Bild), räumt sich selbst weg.
W.konfettiZahl = 0 -- zuletzt gestreute Stücke (für die Prüfungen)
function W.konfetti(eltern: Instance, x: number, y: number, anzahl: number, farben: { Color3 }, z: number)
	local n = if Leistung.stufe >= 3 then anzahl elseif Leistung.stufe == 2 then math.ceil(anzahl * 0.6) else math.ceil(anzahl * 0.3)
	W.konfettiZahl = n
	if n <= 0 then return end
	local feld = neu("Frame", { Name = "Konfetti", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = z }, eltern)
	for i = 1, n do
		local w = math.random() * math.pi * 2
		local weit = 0.12 + math.random() * 0.32
		local px, py = x + math.cos(w) * weit, y + math.sin(w) * weit * 0.7 - 0.12
		local s = neu("Frame", { BackgroundColor3 = farben[(i - 1) % #farben + 1], BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(5 + math.random(0, 6), 8 + math.random(0, 6)), Rotation = math.random(0, 360), ZIndex = z }, feld)
		local auf = 0.35 + math.random() * 0.25
		W.tween(s, auf, { Position = UDim2.fromScale(px, py), Rotation = math.random(0, 720) })
		task.delay(auf, function()
			if s.Parent then W.tween(s, 1.3, { Position = UDim2.fromScale(px + (math.random() - 0.5) * 0.1, 1.1), Rotation = math.random(0, 1400), BackgroundTransparency = 0.4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In) end
		end)
	end
	task.delay(2.1, function()
		if feld.Parent then feld:Destroy() end
	end)
end

-- ---------- Töne ----------
-- Das Modul Ton.luau (eigene Klänge) wird benutzt, sobald es da ist; sonst die vorhandenen Töne der Waffe.
W.ton = nil :: ((string, number?, number?) -> any)?
W.gespielt = {} :: { [string]: number } -- wie oft welcher Klang verlangt wurde (für die Prüfungen)
local ERSATZ: { [string]: { any } } = {
	klick = { "knopf", 1, 0.3 }, kauf = { "coin", 1, 0.5 }, levelauf = { "level", 1, 0.7 }, aufgabe = { "coin", 1.2, 0.4 }, kisteWackeln = { "zaehler", 1, 0.3 }, kisteAuf = { "kiste", 0.8, 0.6 },
	selten1 = { "coin", 1, 0.4 }, selten2 = { "coin", 1.15, 0.45 }, selten3 = { "level", 1.2, 0.5 }, selten4 = { "level", 1, 0.6 }, selten5 = { "sieg", 1, 0.7 }, medaille = { "abschuss", 0.8, 0.5 },
}
local eigen: any = nil
function W.klang(name: string)
	W.gespielt[name] = (W.gespielt[name] or 0) + 1
	if eigen == nil then
		local m = script.Parent:FindFirstChild("Ton")
		local ok, t = false, nil :: any
		if m then ok, t = pcall(require :: any, m) end
		eigen = if ok and type(t) == "table" and type(t.spiele) == "function" then t else false
	end
	if eigen and pcall(eigen.spiele, name) then return end
	local e = ERSATZ[name]
	if e and W.ton then W.ton(e[1], e[2], e[3]) end
end
-- Leises Ticken des Zählwerks
function W.tick(tempo: number)
	if W.ton then W.ton("zaehler", tempo, 0.12) end
end
-- Der Roblox-Chat liegt über unseren Fenstern: solange ein Grund (Menü, Belohnung, Kiste) gilt, ist er weg.
-- Führt das Modul Hud.luau schon Buch darüber, geht es dorthin – sonst zählt diese Datei selbst.
local gruende: { [string]: boolean } = {}
local hud: any = nil
W.chatAn = true
function W.chat(grund: string, weg: boolean)
	gruende[grund] = if weg then true else nil :: any
	W.chatAn = next(gruende) == nil
	if hud == nil then
		local m = script.Parent:FindFirstChild("Hud")
		local ok, t = false, nil :: any
		if m then ok, t = pcall(require :: any, m) end
		hud = if ok and type(t) == "table" and type(t.chat) == "function" then t else false
	end
	if hud and pcall(hud.chat, grund, weg) then return end
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, W.chatAn) end)
end

return W
