--!strict
-- Stellt alle Texte auf die gewählte Sprache um (seit R-0.8) – wie im Browser-Spiel an einer Stelle statt an jedem Text:
-- Jede Beschriftung (TextLabel, TextButton) unter den beobachteten Wurzeln wird übersetzt, sobald sie entsteht oder ihr Text sich ändert.
-- Der deutsche Text bleibt als Merkmal "TextDe" an der Beschriftung, damit das Zurückschalten klappt. Merkmal "Fest" = nie übersetzen.
local RS = game:GetService("ReplicatedStorage")
local S = require(RS.Shared.Sprache)

local T = {}
local wurzeln: { Instance } = {}

local function istText(o: Instance): boolean
	return o:IsA("TextLabel") or o:IsA("TextButton")
end

local function frisch(o: any)
	if o:GetAttribute("Fest") then return end
	local jetzt: string = o.Text
	local de = o:GetAttribute("TextDe")
	if S.sprache == "de" then
		if de == nil then return end
		local aus = o:GetAttribute("TextAus")
		o:SetAttribute("TextDe", nil)
		o:SetAttribute("TextAus", nil)
		if aus == jetzt and de ~= jetzt then o.Text = de end
		return
	end
	-- Hat das Spiel inzwischen einen neuen (deutschen) Text gesetzt? Dann gilt der.
	if type(de) ~= "string" or o:GetAttribute("TextAus") ~= jetzt then
		de = jetzt
		o:SetAttribute("TextDe", de)
	end
	local ziel = S.t(de :: string)
	o:SetAttribute("TextAus", ziel)
	if ziel ~= jetzt then o.Text = ziel end
end

local function anmelden(o: Instance)
	if not istText(o) then return end
	local o1: any = o
	o1:GetPropertyChangedSignal("Text"):Connect(function()
		frisch(o)
	end)
	frisch(o)
end

-- Alles unter dieser Wurzel übersetzen, auch was später dazukommt
function T.beobachten(wurzel: Instance)
	table.insert(wurzeln, wurzel)
	wurzel.DescendantAdded:Connect(anmelden)
	for _, o in wurzel:GetDescendants() do anmelden(o) end
end

-- Nur ein bestimmtes Kind beobachten (z. B. die Lobby im Workspace), auch wenn es erst später kommt oder neu gebaut wird.
-- Den ganzen Workspace zu beobachten wäre teuer: Jedes neue Bauteil (tausende je Karte, dazu jeder Schuss-Effekt) riefe den Übersetzer.
function T.beobachtenKind(eltern: Instance, name: string)
	local function pruefen(k: Instance)
		if k.Name == name and not table.find(wurzeln, k) then
			T.beobachten(k)
			k.Destroying:Connect(function()
				local i = table.find(wurzeln, k)
				if i then table.remove(wurzeln, i) end
			end)
		end
	end
	eltern.ChildAdded:Connect(pruefen)
	for _, k in eltern:GetChildren() do pruefen(k) end
end

function T.sprache(sprache: string)
	S.setzen(sprache)
	for _, w in wurzeln do
		for _, o in w:GetDescendants() do
			if istText(o) then frisch(o) end
		end
	end
end

function T.welche(): string
	return S.sprache
end

return T
