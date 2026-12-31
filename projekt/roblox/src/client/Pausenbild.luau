--!strict
-- Gemeinsame Pause am Bildschirm: die Karte mit der Anfrage (P oder Knopf stimmt zu) und das Bild, solange alles steht (mit „Weiter“ und dem Herunterzählen).
-- Entschieden wird auf dem Server (Pause.luau); hier hält nur die eigene Spieluhr mit an.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local Uhr = require(RS.Shared.Uhr)
local Netz = require(RS.Shared.Netz)
local Glas = require(script.Parent.Glas)
local Text = require(script.Parent.Text)
local Ton = require(script.Parent.Ton)

local B = {}
local rgb = Color3.fromRGB
local ROT, WEISS, GRAU, GRUEN, TINTE = rgb(255, 58, 64), rgb(248, 250, 255), rgb(188, 198, 216), rgb(80, 232, 160), rgb(10, 24, 18)
local FETT, NORMAL = Enum.Font.GothamBold, Enum.Font.GothamMedium
B.eingabe = nil :: (() -> string)?
local z: any = nil -- der Pausen-Teil aus dem Stand
local spiel = false -- man steht gerade in einem laufenden Match
local losAb = 0
local gui: ScreenGui? = nil
local karte: Frame, frageOben: TextLabel, frageUnten: TextLabel, jaKnopf: TextButton, neinKnopf: TextButton
local dunkel: Frame, gross: TextLabel, wer: TextLabel, rest: TextLabel, weiter: TextButton
local letzteZahl = 0

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function setz(o: any, was: string, wert: any)
	if o[was] ~= wert then o[was] = wert end
end
local function schrift(eltern: Instance, n: string, gr: number, font: Enum.Font, farbe: Color3, pos: UDim2, groesse: UDim2, mitte: boolean): TextLabel
	local l: TextLabel = neu("TextLabel", { Name = n, BackgroundTransparency = 1, Text = "", Font = font, TextColor3 = farbe, TextScaled = true, TextXAlignment = if mitte then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left, Position = pos, Size = groesse, ZIndex = 4 }, eltern)
	neu("UITextSizeConstraint", { MaxTextSize = gr, MinTextSize = 8 }, l)
	return l
end
local function druecker(eltern: Instance, n: string, farbe: Color3, schriftFarbe: Color3, pos: UDim2, groesse: UDim2, tun: () -> ()): TextButton
	local b: TextButton = neu("TextButton", { Name = n, Text = "", Font = FETT, TextScaled = true, TextColor3 = schriftFarbe, BackgroundColor3 = farbe, BackgroundTransparency = 0.08, BorderSizePixel = 0, Position = pos, Size = groesse, ZIndex = 5 }, eltern)
	neu("UICorner", { CornerRadius = UDim.new(0, 10) }, b)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6) }, b)
	neu("UITextSizeConstraint", { MaxTextSize = 17, MinTextSize = 8 }, b)
	b.Activated:Connect(function() tun() end)
	return b
end
local function bauen()
	if gui then return end
	local g: ScreenGui = neu("ScreenGui", { AutoLocalize = false, Name = "Pausenbild", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 40 })
	karte = neu("Frame", { Name = "Anfrage", Visible = false, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.2, 0), Size = UDim2.new(0.92, 0, 0, 92), ZIndex = 3 }, g)
	neu("UISizeConstraint", { MaxSize = Vector2.new(400, 92) }, karte)
	Glas.tafel(karte, 14, ROT, 0.16)
	frageOben = schrift(karte, "Oben", 18, FETT, WEISS, UDim2.fromOffset(16, 8), UDim2.new(1, -32, 0, 22), false)
	frageUnten = schrift(karte, "Unten", 13, NORMAL, GRAU, UDim2.fromOffset(16, 31), UDim2.new(1, -32, 0, 17), false)
	jaKnopf = druecker(karte, "Ja", GRUEN, TINTE, UDim2.new(0, 14, 0, 53), UDim2.new(0.62, -20, 0, 32), function() B.druck() end)
	neinKnopf = druecker(karte, "Nein", rgb(52, 58, 72), WEISS, UDim2.new(0.62, 2, 0, 53), UDim2.new(0.38, -16, 0, 32), function() Netz.holen("Aktion"):FireServer("pause", false) end)
	dunkel = neu("Frame", { Name = "Pause", Visible = false, Active = true, BackgroundColor3 = rgb(6, 8, 14), BackgroundTransparency = 0.42, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, g)
	neu("TextButton", { Name = "MausFrei", Modal = true, Selectable = false, AutoButtonColor = false, Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1 }, dunkel)
	local tafel: Frame = neu("Frame", { Name = "Tafel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(0.92, 0, 0, 232), ZIndex = 2 }, dunkel)
	neu("UISizeConstraint", { MaxSize = Vector2.new(430, 232) }, tafel)
	Glas.tafel(tafel, 20, ROT, 0.12)
	gross = schrift(tafel, "Gross", 64, FETT, WEISS, UDim2.fromOffset(20, 16), UDim2.new(1, -40, 0, 76), true)
	wer = schrift(tafel, "Wer", 17, NORMAL, WEISS, UDim2.fromOffset(20, 96), UDim2.new(1, -40, 0, 24), true)
	rest = schrift(tafel, "Rest", 14, NORMAL, GRAU, UDim2.fromOffset(20, 122), UDim2.new(1, -40, 0, 20), true)
	weiter = druecker(tafel, "Weiter", GRUEN, TINTE, UDim2.new(0.5, -120, 0, 160), UDim2.fromOffset(240, 50), function() B.druck() end)
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	Text.beobachten(g)
	gui = g
end

-- Anfragen, zustimmen oder weiterspielen – der Server weiß, was gerade dran ist
function B.druck()
	if not spiel then return end
	Ton.ton("klick", 1, 0.5)
	Netz.holen("Aktion"):FireServer("pause", true)
end
function B.kann(): boolean return spiel end
function B.steht(): boolean return z ~= nil and z.an == true end
-- P am PC. Controller: Steuerkreuz rechts stimmt einer Anfrage zu; angefragt wird dort im Menü. Wahr: verbraucht
function B.taste(k: Enum.KeyCode): boolean
	if not spiel then return false end
	if k == Enum.KeyCode.P then
		B.druck()
		return true
	end
	if k == Enum.KeyCode.DPadRight and z and not z.an and z.dabei and not z.ich then
		B.druck()
		return true
	end
	return false
end

function B.stand(s: any)
	local p = if type(s) == "table" and s.phase == "spiel" and type(s.pause) == "table" then s.pause else nil
	spiel = type(s) == "table" and s.phase == "spiel" and not s.untaetig
	local vorher = B.steht()
	local alteFrage = z ~= nil and not z.an
	z = p
	if p and p.an then Uhr.halt() else Uhr.weiter() end
	if not p and not gui then return end
	bauen()
	local art = if B.eingabe then B.eingabe() else "tastatur"
	local fragt = p ~= nil and not p.an and p.dabei == true
	setz(karte, "Visible", fragt)
	if fragt then
		setz(frageOben, "Text", if p.ich then "Pause angefragt" else tostring(p.wer) .. " möchte eine Pause")
		setz(frageUnten, "Text", p.ja .. " von " .. p.alle .. " haben zugestimmt · Restzeit " .. p.rest .. " s")
		setz(jaKnopf, "Text", if art == "tastatur" then "P: ZUSTIMMEN" else "ZUSTIMMEN")
		setz(neinKnopf, "Text", "WEITERSPIELEN")
		setz(jaKnopf, "Visible", not p.ich)
		setz(neinKnopf, "Visible", not p.ich)
		setz(karte, "Size", UDim2.new(0.92, 0, 0, if p.ich then 58 else 92))
		if not alteFrage then Ton.ton("klick", 0.8, 0.7) end
	end
	local steht = p ~= nil and p.an == true
	setz(dunkel, "Visible", steht)
	if steht then
		losAb = if p.los then Uhr.os.echt() + p.los else 0
		setz(wer, "Text", "Gefragt hat " .. tostring(p.wer))
		setz(weiter, "Text", if art == "tastatur" then "P: WEITER" else "WEITER")
		setz(weiter, "Visible", losAb == 0)
		setz(rest, "Text", if losAb > 0 then "Gleich geht es weiter" else "Alles steht still. Noch höchstens " .. string.format("%d:%02d", p.rest // 60, p.rest % 60))
		B.bild()
		if not vorher then
			letzteZahl = 0
			if art == "pad" then GuiService.SelectedObject = weiter end
		end
	elseif vorher then
		if GuiService.SelectedObject == weiter then GuiService.SelectedObject = nil end
	end
end
-- in jedem Bild: das Herunterzählen
function B.bild()
	if not gui or not z or not z.an then return end
	local n = if losAb > 0 then math.clamp(math.ceil(losAb - Uhr.os.echt()), 1, 9) else 0
	setz(gross, "Text", if n > 0 then tostring(n) else "PAUSE")
	if n ~= letzteZahl and n > 0 then Ton.ton("countdown", 1, 0.6) end
	letzteZahl = n
end

return B
