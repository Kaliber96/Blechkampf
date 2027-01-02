--!strict
-- Karte „Pass+ für immer“ auf der Pass-Seite (Nummer und Sperre in Verkauf.luau; ausgeschaltet gibt es die Karte nicht).
-- Preis und Kauffenster kommen aus Kauffenster.luau, freigeschaltet wird allein auf dem Server (Kauf.luau).
local RS = game:GetService("ReplicatedStorage")
local Verkauf = require(RS.Shared.Verkauf)
local F: any = require(RS.Shared.Fortschritt)
local W = require(script.Parent.Werk)
local Kauffenster = require(script.Parent.Kauffenster)
local neu = W.neu

local K = {}
K.FRIST = Kauffenster.FRIST
K.fensterZu = Kauffenster.zu
local G: any, B: any = nil, nil -- B: Bausteine des Menüs (wie in Seiten.luau)
local knopfDa: any, satzDa: any = nil, nil -- gerade gezeigter Kaufknopf und der Satz darüber
local schauUm = -1e9

-- Knopf und Satz an Ort und Stelle ändern: Ein neuer Aufbau der Seite nähme dem Controller die Auswahl weg
local function anpassen()
	local k = knopfDa
	if not k or not k.Parent then return end
	local p = Kauffenster.preis("passplus")
	k.Visible = p.verkauft
	k.Text = if p.zahl then "Kaufen · " .. B.zahl(p.zahl) .. " Robux" else "Preis ansehen"
	satzDa.Visible = not p.verkauft
end

-- ---------- Die Karte ----------
local STAND: { [string]: string } = {
	gehoert = "Gehört dir für immer. Danke!",
	prueft = "Wird gerade geprüft …",
	aus = "Roblox ist gerade nicht erreichbar. Es wird von selbst weiter geprüft, nichts geht verloren.",
	gesperrt = "Für dein Konto nicht verfügbar. Mit Coins oder Juwelen geht es weiter für eine Saison.",
}
function K.karte(nr: number, pass: any)
	local r = pass.robux
	knopfDa, satzDa = nil, nil
	if type(r) ~= "table" then return end
	if os.clock() - schauUm > 30 then
		schauUm = os.clock()
		B.senden("passSchau") -- vielleicht hat er ihn inzwischen auf der Webseite gekauft
	end
	local eng = G.schmal()
	local karte = neu("Frame", { Name = "KaufKarte", BackgroundColor3 = W.WEISS, BackgroundTransparency = 0.9, BorderSizePixel = 0, LayoutOrder = nr, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 11 }, B.inhalt)
	W.rund(karte, 10)
	W.strich(karte, if r.s == "gehoert" then W.GRUEN else W.AKZENT, 1.8, 0.25)
	neu("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12) }, karte)
	neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) }, karte)
	local platz = 0
	local function satz(name: string, t: string, gross: number, farbe: Color3?, fett: boolean?): any
		platz += 1
		return neu("TextLabel", { Name = name, BackgroundTransparency = 1, Text = t, TextSize = gross, Font = if fett then W.FETT else W.NORMAL, TextColor3 = farbe or W.WEISS, TextStrokeColor3 = W.BG, TextStrokeTransparency = W.umriss(farbe),
			Size = UDim2.new(1, 0, 0, gross + 4), AutomaticSize = Enum.AutomaticSize.Y, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = platz, ZIndex = 12 }, karte)
	end
	local gross = if eng then 14 else 15
	satz("Kopf", "Pass+ für immer", if eng then 18 else 20, W.WEISS, true)
	if r.s == "gehoert" then
		satz("Stand", STAND.gehoert, gross, W.GRUEN, true)
	else
		satz("Was", "Einmal kaufen, dann ist die Pass+-Reihe jede Saison frei. Kein Abo.", gross)
	end
	satz("Spielen", "Die Belohnungen schaltest du durch Spielen frei: " .. F.D.PASS.stufen .. " Stufen je Saison.", gross)
	local fest = pass.ersatz == true or r.s == "gesperrt" -- ohne Kisten; auch wer nicht kaufen kann, sieht vorher, was es bei ihm wäre
	local I = Verkauf.inhalt(fest, pass.s)
	satz("Inhalt", "Je Saison: " .. B.zahl(I.coins) .. " Coins · " .. B.zahl(I.juwelen) .. " Juwelen" .. (if I.kisten > 0 then " · Kisten: " .. I.kisten else ""), gross)
	if I.skin then satz("Monat", "Der Skin auf der letzten Stufe wechselt jeden Monat.", gross) end
	if I.skin then satz("Skin", "Auf Stufe " .. I.stufen .. " der Skin „" .. F.teilName({ k = "i", t = "s", i = I.skin }) .. "“. Hast du ihn schon: " .. I.ersatz .. " Juwelen.", gross) end
	if fest then satz("Ersatz", "Für dein Konto gibt es im Pass+ feste Coins statt Kisten.", gross, W.GRAU) end
	if r.s ~= "gehoert" and pass.saison == true then
		satz("Saison", "In dieser Saison hast du Pass+ schon. Der Kauf bringt dir erst ab der nächsten Saison etwas.", gross, W.GRUEN, true)
	end
	if r.s ~= "gehoert" and r.s ~= "kaufen" then satz("Stand", STAND[r.s] or STAND.prueft, gross, W.GRAU, true) end
	if r.probe == true then satz("Probe", "Eine Gratis-Probe schaltet den Pass+ nicht frei.", gross, W.GRAU) end
	local chancen = I.kisten > 0
	if r.s ~= "kaufen" and not chancen then return end
	if r.s == "kaufen" then
		satzDa = satz("NichtDa", "Gerade nicht im Verkauf.", gross, W.GRAU, true)
		satzDa.Visible = false
	end
	-- Handy: Knöpfe hoch genug für den Daumen, der Kaufknopf über die volle Breite
	local reihe = neu("Frame", { Name = "Knoepfe", BackgroundTransparency = 1, LayoutOrder = 50, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 12 }, karte)
	neu("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, FillDirection = if eng then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8) }, reihe)
	local function taste(name: string, t: string, farbe: Color3?, platz2: number, klick: () -> ()): any
		local k: any = B.knopf(reihe, t, farbe, klick)
		k.Name, k.LayoutOrder, k.ZIndex = name, platz2, 13
		k.Size = if eng then UDim2.new(1, 0, 0, 44) else UDim2.fromOffset(230, 40)
		k.TextScaled = true
		neu("UITextSizeConstraint", { MaxTextSize = 16, MinTextSize = 9 }, k)
		neu("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 9), PaddingBottom = UDim.new(0, 9) }, k)
		return k
	end
	if r.s == "kaufen" then
		knopfDa = taste("RobuxKaufen", "Preis ansehen", W.AKZENT, 1, function()
			W.klang("klick")
			B.senden("robuxPass")
		end)
		anpassen()
		Kauffenster.preisLaden("passplus")
	end
	if chancen then
		taste("ChancenZeigen", "Chancen der Kisten ansehen", nil, 2, function()
			W.klang("klick")
			G.menu(true, "kistenkauf")
		end)
	end
end

function K.start(g: any, bausteine: any)
	G, B = g, bausteine
	if not Verkauf.an() then return end
	Kauffenster.preisLaden("passplus")
	Kauffenster.beiPreis(function(id: string)
		if id == "passplus" then anpassen() end
	end)
end

return K
