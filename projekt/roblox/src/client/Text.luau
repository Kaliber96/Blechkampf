--!strict
-- Stellt alle Texte auf die gewählte Sprache um (seit R-0.8) – wie im Browser-Spiel an einer Stelle statt an jedem Text:
-- Jede Beschriftung (TextLabel, TextButton) unter den beobachteten Wurzeln wird übersetzt, sobald sie entsteht oder ihr Text sich ändert.
-- (Darum haben alle eigenen Anzeigen AutoLocalize = false: Sonst übersetzte Roblox noch einmal darüber.)
-- Der deutsche Text bleibt als Merkmal "TextDe" an der Beschriftung: Daraus entsteht nach einem Wechsel jede andere Sprache, und das
-- Zurückschalten auf Deutsch ergibt wieder genau den alten Text. Merkmal "Fest" = nie übersetzen (Namen, Zeichen).
-- Setzt das Spiel einen Text selbst aus Übersetztem und Festem zusammen (ein Name und dahinter „(du)“), gehört er in T.fest().
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local S = require(RS.Shared.Sprache)
local D: any = require(RS.Shared.Daten)

local T = {}
local wurzeln: { Instance } = {}
local selbst: { [any]: { [string]: () -> string } } = {} -- Beschriftung → Eigenschaft → fertiger Text (T.fest)
local danach: { () -> () } = {}

-- Namen von Spielern und Bots werden nie übersetzt, auch wenn jemand „Welle“ oder „Krone“ heißt
for _, n in D.BOTNAMEN do S.nameMerken(n) end
local function spielerDa(p: Player)
	S.nameMerken(p.DisplayName)
	S.nameMerken(p.Name)
end
Players.PlayerAdded:Connect(spielerDa)
for _, p in Players:GetPlayers() do spielerDa(p) end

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

-- Fertiger Text: text() setzt ihn selbst zusammen und übersetzt dabei, was zu übersetzen ist. Nach einem Sprachwechsel wird text() noch einmal
-- gerufen. feld = andere Eigenschaft als „Text“ (z. B. „PlaceholderText“ eines Eingabefelds).
function T.fest(o: any, text: () -> string, feld: string?)
	local f = feld or "Text"
	if not selbst[o] then
		selbst[o] = {}
		o.Destroying:Connect(function() selbst[o] = nil end)
	end
	selbst[o][f] = text
	if f == "Text" then o:SetAttribute("Fest", true) end
	o[f] = text()
end

-- Nach jedem Sprachwechsel aufrufen (für Texte, die nicht an einer Beschriftung unter unseren Wurzeln stehen)
function T.beiWechsel(f: () -> ())
	table.insert(danach, f)
end

function T.sprache(sprache: string)
	S.setzen(sprache)
	for _, w in wurzeln do
		for _, o in w:GetDescendants() do
			if istText(o) then frisch(o) end
		end
	end
	for o, felder in selbst do
		for f, text in felder do o[f] = text() end
	end
	for _, f in danach do f() end
end

function T.welche(): string
	return S.sprache
end

return T
