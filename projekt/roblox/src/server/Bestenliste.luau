--!strict
-- Bestenliste in der Lobby (seit R-1.2): zwei Tafeln mit je zwei Listen – diese Woche, Abschüsse insgesamt, höchstes Level, dieser Server.
-- Die Werte liegen in sortierten Speichern (OrderedDataStore). Sparsam: Der Server schreibt nur geänderte Werte, liest alle 150 s die besten 10
-- und merkt sich Namen. Ohne Speicher (Roblox Studio ohne API-Zugriff) zeigen alle Listen die Spieler dieses Servers.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local R = require(RS.Shared.Regeln)
local F = require(RS.Shared.Fortschritt)
local Spielstand: any = require(script.Parent.Spielstand)

local Parcours = require(RS.Shared.Parcours)
local HM = require(game:GetService("ReplicatedStorage").Shared.Hallenmass)
local B = {}
B.TAKT = 150 -- Sekunden zwischen zwei Runden
B.ANZAHL = 10

type Zeile = { id: number, wert: number }
local LISTEN: { { id: string, titel: string, unter: string } } = {
	{ id = "woche", titel = "DIESE WOCHE", unter = "Abschüsse seit Montag" },
	{ id = "kills", titel = "ABSCHÜSSE", unter = "die besten Spieler aller Zeiten" },
	{ id = "level", titel = "LEVEL", unter = "am weitesten gekommen" },
	{ id = "server", titel = "DIESER SERVER", unter = "Abschüsse deiner Mitspieler" },
	{ id = "parcours", titel = "HEUTE OBEN", unter = "die schnellsten Läufe im Schrott-Parcours" }, -- hängt am Eingang des Parcours (B.parcours)
}
local GESPEICHERT = { "woche", "kills", "level", "parcours" } -- diese liegen im Speicher, „server“ nicht
local GOLD, SILBER, BRONZE = "#ffd24a", "#d5deee", "#e8a06a"

local gelesen: { [string]: { Zeile } } = {} -- zuletzt gelesene Listen
local geschrieben: { [string]: number } = {} -- Speicher + Spieler → zuletzt geschriebener Wert
local namen: { [number]: string } = {}
local felder: { [string]: { platz: TextLabel, name: TextLabel, wert: TextLabel, leer: TextLabel } } = {}
local ohneSpeicher = false
B.anfragen = 0 -- so viele Anfragen gingen an den Speicher (für die Prüfungen)

local function woche(): number
	return F.wocheNr(R.tagNr(os.time()))
end
-- Feste Namen: Verlangt jemand die Löschung seiner Daten, findet Roblox sie nur über Vorlagen mit festem Speichernamen (ROBLOX-SEITE.md)
local function lagerName(id: string): string
	return "Blechduell_Best_" .. id .. (if id == "woche" then "_v2" else "_v1")
end
-- Die Wochenliste liegt für alle Wochen in einem Speicher: Wochennummer × 10 Millionen + Abschüsse. So steht die laufende Woche von selbst oben.
local JE_WOCHE = 10000000
B.JE_WOCHE = JE_WOCHE
local function wochenWert(k: number): number
	return woche() * JE_WOCHE + math.min(k, JE_WOCHE - 1)
end

-- Level samt XP als eine ganze Zahl (so sortiert der Speicher richtig, auch bei gleichem Level) und zurück
local JE_PRESTIGE = R.xpMax() + 1
function B.levelWert(pr: number, xp: number): number
	return pr * JE_PRESTIGE + xp
end
function B.levelText(wert: number): string
	local pr = math.floor(wert / JE_PRESTIGE)
	local l = (R.level(wert % JE_PRESTIGE))
	return if pr > 0 then "P" .. pr .. " · " .. l else tostring(l)
end

local function werte(p: any): { [string]: number }
	local heute = R.tagNr(os.time())
	return { parcours = if p.pc.t == heute and p.pc.h > 0 then Parcours.rangWert(heute, p.pc.h) else 0, woche = if p.wk.w == woche() then p.wk.k else 0, kills = p.st.kills, server = p.st.kills, level = B.levelWert(p.pr, p.xp) }
end

local function frei(art: string): boolean
	local ok, n = pcall(function()
		return DataStoreService:GetRequestBudgetForRequestType((Enum.DataStoreRequestType :: any)[art])
	end)
	return not ok or type(n) ~= "number" or n > 0
end

local function anfrage<T>(id: string, f: (OrderedDataStore) -> T): T?
	if ohneSpeicher then return nil end
	B.anfragen += 1
	local ok, erg = pcall(function()
		return f(DataStoreService:GetOrderedDataStore(lagerName(id)))
	end)
	if ok then return erg end
	local meldung = string.lower(tostring(erg))
	local studio = game:GetService("RunService"):IsStudio() and (string.find(meldung, "studio", 1, true) or string.find(meldung, "api services", 1, true))
	if studio or string.find(meldung, "publish", 1, true) then
		ohneSpeicher = true -- in Studio ohne API-Zugriff oder in einem nie veröffentlichten Spiel hilft Wiederholen nicht
	else
		warn("[Blechduell] Bestenliste:", erg)
	end
	return nil
end

-- Werte eines Spielers eintragen, soweit sie sich geändert haben. Wer seinen Stand nicht laden konnte, wird nicht eingetragen,
-- ebenso die Testspieler aus Roblox Studio (Konto-Nummern unter 0): Mit API-Zugriff schreibt Studio in dieselben Listen wie das echte Spiel.
function B.schreiben(sp: Player, p: any)
	if ohneSpeicher or sp.UserId <= 0 or p.bs or not Spielstand.gespeichert(sp) then return end -- p.bs: Stand aus dem Besitzer-Menü
	local w = werte(p)
	for _, id in GESPEICHERT do
		local schluessel = lagerName(id) .. "/" .. sp.UserId
		local v = math.floor(w[id])
		local da = v > 0
		if id == "woche" then v = wochenWert(v) end
		if da and geschrieben[schluessel] ~= v and frei("SetIncrementSortedAsync") then
			if anfrage(id, function(l: OrderedDataStore): boolean
				l:SetAsync(tostring(sp.UserId), v)
				return true
			end) then
				geschrieben[schluessel] = v
			end
		end
	end
end

local function lesen(id: string)
	if ohneSpeicher or not frei("GetSortedAsync") then return end
	local seite: any = anfrage(id, function(l: OrderedDataStore): any
		return l:GetSortedAsync(false, B.ANZAHL + 10):GetCurrentPage()
	end)
	if type(seite) ~= "table" then return end
	local liste: { Zeile } = {}
	for _, x in seite do -- ein paar mehr als nötig: Testspieler aus Studio und frühere Wochen fallen weg
		local nr, v = tonumber(x.key), tonumber(x.value)
		if v and id == "woche" then v = if math.floor(v / JE_WOCHE) == woche() then v % JE_WOCHE else nil end
		if nr and v and nr > 0 then table.insert(liste, { id = nr, wert = v }) end
	end
	gelesen[id] = liste
end

-- Die besten 10 einer Liste: was der Speicher zuletzt sagte, dazu die Spieler dieses Servers mit ihren frischen Werten
function B.liste(id: string): { Zeile }
	local je: { [number]: number } = {}
	if id ~= "server" then
		local heute = R.tagNr(os.time())
		for _, z in gelesen[id] or {} do
			if id ~= "parcours" or Parcours.rangZeit(heute, z.wert) then je[z.id] = z.wert end -- um Mitternacht beginnt die Tafel neu
		end
	end
	for _, sp in Players:GetPlayers() do
		local p = Spielstand.von(sp)
		if p and not p.bs and (ohneSpeicher or id == "server" or Spielstand.gespeichert(sp)) then
			je[sp.UserId] = werte(p)[id]
			namen[sp.UserId] = sp.Name
		end
	end
	local l: { Zeile } = {}
	for nr, v in je do
		if v > 0 then table.insert(l, { id = nr, wert = v }) end
	end
	table.sort(l, function(a: Zeile, b: Zeile) return if a.wert ~= b.wert then a.wert > b.wert else a.id < b.id end)
	for i = #l, B.ANZAHL + 1, -1 do l[i] = nil end
	return l
end

local function punkte(n: number): string
	local s, k = tostring(math.floor(n)), 1
	while k > 0 do s, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1.%2") end
	return s
end

function B.zeigen()
	for _, L in LISTEN do
		local f = felder[L.id]
		if f then
			local a: { string }, b: { string }, c: { string } = {}, {}, {}
			for i, z in B.liste(L.id) do
				local name = namen[z.id] or "…"
				if #name > 16 then name = string.sub(name, 1, 15) .. "…" end
				local farbe = if i == 1 then GOLD elseif i == 2 then SILBER elseif i == 3 then BRONZE else nil
				local function text(t: string): string
					return if farbe then '<font color="' .. farbe .. '">' .. t .. "</font>" else t
				end
				a[i] = text(tostring(i))
				b[i] = text(name)
				c[i] = text(if L.id == "parcours" then Parcours.zeit(Parcours.rangZeit(R.tagNr(os.time()), z.wert) or 0) elseif L.id == "level" then B.levelText(z.wert) else punkte(z.wert))
			end
			f.platz.Text = table.concat(a, "\n")
			f.name.Text = table.concat(b, "\n")
			f.leer.Visible = #b == 0
			f.wert.Text = table.concat(c, "\n")
		end
	end
end

-- Namen der fremden Spieler holen (jeden nur einmal; was misslingt, kommt in der nächsten Runde wieder dran)
local function namenHolen()
	for _, L in LISTEN do
		for _, z in B.liste(L.id) do
			if not namen[z.id] then
				local ok, n = pcall(function() return Players:GetNameFromUserIdAsync(z.id) end)
				if ok and type(n) == "string" then namen[z.id] = n end
			end
		end
	end
end

local laeuft = false
function B.runde()
	if laeuft or #Players:GetPlayers() == 0 then return end
	laeuft = true
	local ok, f = pcall(function()
		for _, sp in Players:GetPlayers() do
			local p = Spielstand.von(sp)
			if p then B.schreiben(sp, p) end
		end
		for _, id in GESPEICHERT do lesen(id) end
		namenHolen()
		B.zeigen()
	end)
	laeuft = false
	if not ok then warn("[Blechduell] Bestenliste:", f) end
end

function B.start()
	Spielstand.nachGehen = B.schreiben
	task.spawn(function()
		task.wait(8) -- erst sollen die ersten Spielstände geladen sein
		local w = woche()
		while true do
			if w ~= woche() then -- neue Woche: die alte Liste gilt nicht mehr
				w = woche()
				gelesen.woche = {}
			end
			B.runde()
			task.wait(B.TAKT)
		end
	end)
end

-- ---------- Tafeln ----------
local STAHL2 = Color3.fromRGB(30, 35, 48)
local function teil(o: Instance, name: string, size: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = farbe
	p.Material = mat
	p.Parent = o
	return p
end
local function schrift(eltern: Instance, x: number, breite: number, y: number, hoehe: number, groesse: number, farbe: Color3, seite: Enum.TextXAlignment): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(x, y)
	t.Size = UDim2.fromScale(breite, hoehe)
	t.Text = ""
	t.TextSize = groesse
	t.Font = Enum.Font.GothamBold
	t.TextColor3 = farbe
	t.TextXAlignment = seite
	t.TextYAlignment = Enum.TextYAlignment.Top
	t.Parent = eltern
	return t
end

-- Zwei Tafeln an der Ost- und Westwand der Halle; sie gehören zur Lobby und verschwinden mit ihr
function B.bauen(eltern: Instance, mitte: Vector3)
	felder = {}
	for nr = 1, 2 do
		-- über Werkstatt (Osten) und Ersatzteil-Theke (Westen), 1,2-mal so groß wie bis zum 25.12.: Die Halle ist weiter geworden
		local cf = HM.platz(mitte, if nr == 1 then HM.WERKSTATT else 360 - HM.WERKSTATT, HM.RADIUS - 3.4) * CFrame.new(0, 24, 0) * CFrame.Angles(0, math.pi, 0) -- −Z zeigt zur Mitte
		local farbe = if nr == 1 then Color3.fromRGB(255, 58, 64) else Color3.fromRGB(61, 252, 255)
		teil(eltern, "BestenRahmen", Vector3.new(42.5, 22, 1.2), cf, STAHL2, Enum.Material.Metal)
		teil(eltern, "BestenKante", Vector3.new(41.5, 21.1, 0.2), cf * CFrame.new(0, 0, -0.65), farbe, Enum.Material.Neon)
		local bild = teil(eltern, "BestenTafel", Vector3.new(40.8, 20.4, 0.3), cf * CFrame.new(0, 0, -0.8), Color3.fromRGB(8, 12, 22), Enum.Material.SmoothPlastic)
		for _, x in { -18, 18 } do
			teil(eltern, "BestenPfosten", Vector3.new(1.4, 14, 1.4), cf * CFrame.new(x, -17, 0), STAHL2, Enum.Material.Metal)
		end
		local sg = Instance.new("SurfaceGui")
		sg.AutoLocalize = false
		sg.Face = Enum.NormalId.Front
		sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		sg.PixelsPerStud = 40 / 1.2
		sg.LightInfluence = 0
		sg.Brightness = 1.4
		sg.Parent = bild
		for halb = 0, 1 do
			local L = LISTEN[(nr - 1) * 2 + halb + 1]
			local x = 0.02 + halb * 0.5
			local titel = schrift(sg, x, 0.46, 0.03, 0.1, 58, farbe, Enum.TextXAlignment.Center)
			titel.Font = Enum.Font.GothamBlack
			titel.Text = L.titel
			schrift(sg, x, 0.46, 0.125, 0.05, 26, Color3.fromRGB(160, 172, 198), Enum.TextXAlignment.Center).Text = L.unter
			local weiss = Color3.fromRGB(235, 240, 250)
			local f = {
				platz = schrift(sg, x, 0.05, 0.2, 0.78, 38, weiss, Enum.TextXAlignment.Right),
				name = schrift(sg, x + 0.065, 0.28, 0.2, 0.78, 38, weiss, Enum.TextXAlignment.Left),
				wert = schrift(sg, x + 0.345, 0.115, 0.2, 0.78, 38, weiss, Enum.TextXAlignment.Right),
				leer = schrift(sg, x + 0.05, 0.36, 0.42, 0.4, 44, farbe, Enum.TextXAlignment.Center),
			}
			f.leer.Text = "Noch leer – spiel ein Match, dann steht hier dein Name!"
			f.leer.TextWrapped = true
			for _, t in { f.platz, f.name, f.wert } do
				t.RichText = true
				t.LineHeight = 1.12
				t:SetAttribute("Fest", true) -- Namen und Zahlen werden nie übersetzt
			end
			felder[L.id] = f
		end
	end
	B.zeigen()
end

-- Tafel am Eingang des Parcours: die schnellsten Läufe von heute (cf: Mitte der Tafel, −Z zeigt zum Betrachter)
function B.parcours(eltern: Instance, cf: CFrame)
	local L = LISTEN[5]
	local farbe = Color3.fromRGB(255, 200, 74)
	local rahmen = teil(eltern, "PcTafelRahmen", Vector3.new(11.4, 9.4, 0.6), cf * CFrame.new(0, 0, 0.45), STAHL2, Enum.Material.Metal)
	teil(eltern, "PcTafelKante", Vector3.new(11, 9, 0.12), cf * CFrame.new(0, 0, 0.09), farbe, Enum.Material.Neon)
	rahmen.CanCollide = true
	local bild = teil(eltern, "PcTafel", Vector3.new(10.7, 8.7, 0.12), cf * CFrame.new(0, 0, -0.03), Color3.fromRGB(8, 12, 22), Enum.Material.SmoothPlastic)
	for _, x in { -4.4, 4.4 } do teil(eltern, "PcTafelBein", Vector3.new(0.6, 6.4, 0.6), cf * CFrame.new(x, -3.6, 0.9), STAHL2, Enum.Material.Metal).CanCollide = true end
	local sg = Instance.new("SurfaceGui")
	sg.AutoLocalize = false
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 50
	sg.LightInfluence = 0
	sg.Brightness = 1.4
	sg.Parent = bild
	local titel = schrift(sg, 0.04, 0.92, 0.03, 0.12, 46, farbe, Enum.TextXAlignment.Center)
	titel.Font = Enum.Font.GothamBlack
	titel.Text = L.titel
	schrift(sg, 0.04, 0.92, 0.14, 0.06, 19, Color3.fromRGB(160, 172, 198), Enum.TextXAlignment.Center).Text = L.unter
	local weiss = Color3.fromRGB(235, 240, 250)
	local f = {
		platz = schrift(sg, 0.03, 0.08, 0.23, 0.74, 25, weiss, Enum.TextXAlignment.Right),
		name = schrift(sg, 0.15, 0.56, 0.23, 0.74, 25, weiss, Enum.TextXAlignment.Left),
		wert = schrift(sg, 0.7, 0.26, 0.23, 0.74, 25, weiss, Enum.TextXAlignment.Right),
		leer = schrift(sg, 0.1, 0.8, 0.42, 0.4, 28, farbe, Enum.TextXAlignment.Center),
	}
	f.leer.Text = "Heute war noch niemand oben. Lauf los!"
	f.leer.TextWrapped = true
	for _, t in { f.platz, f.name, f.wert } do
		t.RichText = true
		t.LineHeight = 1.12
		t:SetAttribute("Fest", true)
	end
	felder.parcours = f
	B.zeigen()
end

return B
