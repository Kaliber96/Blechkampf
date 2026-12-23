--!strict
-- Grafik-Stufen, damit das Spiel auf schwachen Geräten flüssig bleibt. Alles hier wirkt nur auf dem eigenen Gerät.
--   3 „Hoch“    – alles an
--   2 „Mittel“  – keine Schatten, keine Sonnenstrahlen, keine Lichthöfe (durchsichtige Leuchtschalen), Partikel in der Luft aus
--   1 „Niedrig“ – zusätzlich kein Leuchten (Bloom), kleine Zierteile an Karte, Lobby und Robotern entfernt
-- „Auto“ (Standard) fängt am Handy bei Mittel, sonst bei Hoch an und schaltet herunter, wenn zu wenige Bilder pro Sekunde kommen.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local L = {}
L.wahl = "auto" -- "auto" | "hoch" | "mittel" | "niedrig"
L.stufe = 3
L.bilder = 60 -- zuletzt gemessene Bilder pro Sekunde
L.geaendert = nil :: ((number) -> ())? -- Rückruf, wenn Auto die Stufe senkt

local KLEIN = 3.2 -- feste Zierteile (Karte, Lobby), deren längste Seite kürzer ist, fallen auf „Niedrig“ weg
local WINZIG = 0.5 -- an Robotern nur Nieten und Schrauben (die Figur soll ihr Gesicht behalten)

-- Reine Zierde erkennt man daran, dass niemand dagegen stößt und kein Schuss sie trifft
local function istZier(t: Instance): boolean
	return t:IsA("BasePart") and not t.CanCollide and not t.CanQuery
end

-- Die Statuen der Lobby (und das Hologramm in der Mitte) sind Roboter: Auch sie behalten Kopf, Arme und Beine
local function statue(t: Instance): boolean
	local m = t:FindFirstAncestorOfClass("Model")
	while m do
		if m.Name == "Statue" or m.Name == "Hologramm" then return true end
		m = m:FindFirstAncestorOfClass("Model")
	end
	return false
end

-- Hängt eine Schrift daran (Schriftzug, Portal-Nummern, Namen der Geräte)? Dann bleibt das Teil, auch wenn es selbst winzig ist
local function traegtSchrift(t: Instance): boolean
	for _, k in t:GetChildren() do
		if k:IsA("BillboardGui") or k:IsA("SurfaceGui") then return true end
	end
	return false
end

local function ueberfluessig(t: BasePart): boolean
	if L.stufe >= 3 then return false end
	if t.Name == "Lichthof" or t.Name == "PortalStrahl" then return true end -- große, fast durchsichtige Flächen kosten am Handy am meisten
	local g = t.Size
	local eltern = t.Parent
	if L.stufe <= 1 and eltern and (eltern.Name == "Zuschauer" or eltern.Name == "Flieger") then return true end -- sonst schwebten nur ihre Augen herum
	if L.stufe <= 1 and t.Name == "Fassade" then return true end -- Bilder an den Wänden: ganz oder gar nicht (ohne kleine und mit leuchtenden Teilen blieben halbe übrig)
	if L.stufe >= 2 then return (t.Name == "Detail" or t.Name == "Fassade") and math.max(g.X, g.Y, g.Z) < 0.75 end -- winzige Einzelheiten der Karten-Details (Schrauben, Lämpchen, Griffe) sieht am Handy niemand
	if t.Name == "SkinTeil" then return false end -- davon gibt es auf „Niedrig“ nur sechs je Roboter, die sollen auch zu sehen sein
	if t.Material == Enum.Material.Neon then return false end -- Lichter und Leuchtstreifen bleiben (sie geben der Karte ihr Gesicht)
	local hutTeil = t.Parent and t.Parent.Name == "Hut" and tonumber(string.match(t.Name, "^Teil(%d+)$"))
	if hutTeil and hutTeil <= 10 then return false end -- ein Hut behält seine Form; nur die letzten kleinen Verzierungen fallen weg
	return math.max(g.X, g.Y, g.Z) < (if t.Anchored and not statue(t) then KLEIN else WINZIG)
end

-- Gehört das Teil zu Karte, Lobby oder einem Roboter? (Die eigene Waffe in der Kamera und Effekte bleiben unangetastet.)
local function imRevier(t: Instance): boolean
	local cam = workspace.CurrentCamera
	if cam and t:IsDescendantOf(cam) then return false end
	local karte, lobby = workspace:FindFirstChild("Karte"), workspace:FindFirstChild("Lobby")
	if karte and t:IsDescendantOf(karte) then return true end
	if lobby and t:IsDescendantOf(lobby) then return true end
	local m = t:FindFirstAncestorOfClass("Model")
	return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end

local wartend: { Instance } = {}
-- nur unsichtbar gestellt; „Hoch“ zeigt sie wieder. Keine schwache Tabelle: Roblox vergisst darin auch Teile, die es noch gibt –
-- sie blieben dann bis zur nächsten Karte unsichtbar. Verschwundene räumt der 4-Sekunden-Takt aus.
local verdeckt: { [BasePart]: boolean } = {}
local function pruefen(t: Instance)
	if L.stufe >= 3 then return end
	if t:IsA("ParticleEmitter") then
		if t.Name == "Treiben" or t.Name == "Dampf" then t.Enabled = false end
		return
	end
	if istZier(t) and ueberfluessig(t :: BasePart) then
		local teil = t :: BasePart
		-- „Niedrig“: feste Teile ganz weg (spart auch Speicher). „Mittel“ stellt sie nur unsichtbar, „Hoch“ holt sie so zurück.
		-- Bewegliche immer nur unsichtbar, sonst fiele ab, was an ihnen hängt
		if teil.Anchored and L.stufe <= 1 then table.insert(wartend, teil) else teil.LocalTransparencyModifier = 1; verdeckt[teil] = true end
	end
end

local function allesPruefen()
	for _, name in { "Karte", "Lobby" } do
		local o = workspace:FindFirstChild(name)
		if o then
			for _, t in o:GetDescendants() do pruefen(t) end
		end
	end
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then
			for _, t in m:GetDescendants() do pruefen(t) end
		end
	end
end

local function licht()
	Lighting.GlobalShadows = L.stufe >= 3
	-- Die Lichtart („Realistic“) steht in default.project.json: Skripte dürfen sie nur lesen. Auf schwachen Geräten senkt Roblox ihre Güte von selbst.
	local wolken = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if wolken then wolken.Enabled = L.stufe >= 2 and Lighting.ClockTime > 6 and Lighting.ClockTime < 18 end -- nachts hat der Server sie aus
	for _, e in Lighting:GetChildren() do
		if e:IsA("SunRaysEffect") then
			e.Enabled = L.stufe >= 3 and e.Intensity > 0
		elseif e:IsA("BloomEffect") then
			e.Enabled = L.stufe >= 2
		end
	end
end

local function setzen(stufe: number)
	local runter = stufe < L.stufe
	L.stufe = stufe
	licht()
	if runter then
		allesPruefen()
	else
		table.clear(wartend) -- was noch nicht weg ist, darf bleiben
		if stufe >= 3 then
			for _, name in { "Karte", "Lobby" } do
				local o = workspace:FindFirstChild(name)
				for _, t in if o then o:GetDescendants() else {} do
					if (t.Name == "Treiben" or t.Name == "Dampf") and t:IsA("ParticleEmitter") then t.Enabled = true end
				end
			end
		end
		local ich = game:GetService("Players").LocalPlayer
		local figur = ich and ich.Character
		for teil in verdeckt do
			if teil.Parent and not (figur and teil:IsDescendantOf(figur)) and not ueberfluessig(teil) then teil.LocalTransparencyModifier = 0 end
		end
		table.clear(verdeckt)
		if stufe < 3 then allesPruefen() end
	end
end

function L.name(): string
	local n = if L.stufe >= 3 then "Hoch" elseif L.stufe == 2 then "Mittel" else "Niedrig"
	return if L.wahl == "auto" then "Auto (" .. n .. ")" else n
end

-- Nächste Einstellung in der Reihe Auto → Hoch → Mittel → Niedrig → Auto
local REIHE = { "auto", "hoch", "mittel", "niedrig" }
function L.weiter()
	L.setze((L.nummer() + 1) % #REIHE)
end
-- Für das Speichern: 0 Auto, 1 Hoch, 2 Mittel, 3 Niedrig
function L.nummer(): number
	return (table.find(REIHE, L.wahl) or 1) - 1
end
function L.setze(nr: number)
	L.wahl = REIHE[nr + 1] or "auto"
	if L.wahl == "auto" then
		setzen(if UIS.TouchEnabled and not UIS.MouseEnabled then 2 else 3) -- der Wächter stellt auf schwachen Geräten von selbst wieder herunter
	else
		setzen(if L.wahl == "hoch" then 3 elseif L.wahl == "mittel" then 2 else 1)
	end
end

function L.start()
	setzen(if UIS.TouchEnabled and not UIS.MouseEnabled then 2 else 3)
	workspace.DescendantAdded:Connect(function(t: Instance)
		if L.stufe >= 3 then return end
		-- Auf „Mittel“ (Standard am Handy) geht es nur um Lichthöfe und Luft-Partikel: alles andere gar nicht erst nachschlagen
		if L.stufe == 2 and t.Name ~= "Lichthof" and t.Name ~= "PortalStrahl" and t.Name ~= "Treiben" and t.Name ~= "Dampf" and t.Name ~= "Detail" and t.Name ~= "Fassade" then return end
		if (t:IsA("BasePart") or t:IsA("ParticleEmitter")) and imRevier(t) then pruefen(t) end
	end)
	-- Aufräumen in kleinen Happen (höchstens 150 Teile je Bild), damit das Entfernen selbst nicht ruckelt
	local zeit, bilder, schlecht, ruhe = 0, 0, 0, 10
	RunService.Heartbeat:Connect(function(dt: number)
		local n = #wartend
		for i = n, math.max(1, n - 149), -1 do
			local t = wartend[i]
			wartend[i] = nil
			if t.Parent and not traegtSchrift(t) then t:Destroy() end
		end
		zeit += dt
		bilder += 1
		if zeit < 4 then return end
		L.bilder = bilder / zeit
		zeit, bilder = 0, 0
		licht() -- der Server setzt das Licht bei jeder neuen Karte neu: eigene Stufe wieder drüberlegen
		for t in verdeckt do
			if not t:IsDescendantOf(workspace) then verdeckt[t] = nil end
		end
		if ruhe > 0 then
			ruhe -= 4 -- die ersten Sekunden (Laden) zählen nicht
			return
		end
		if L.wahl ~= "auto" or L.stufe <= 1 then return end
		-- Zwei Messfenster hintereinander unter 40 Bildern: eine Stufe runter
		schlecht = if L.bilder < 40 then schlecht + 1 else 0
		if schlecht >= 2 then
			schlecht = 0
			ruhe = 8
			setzen(L.stufe - 1)
			if L.geaendert then L.geaendert(L.stufe) end
		end
	end)
end

return L
