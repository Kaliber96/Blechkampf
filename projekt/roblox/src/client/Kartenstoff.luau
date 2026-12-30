--!strict
-- Kartenstoff (25.12.): zeigt auf dem eigenen Gerät die Stoffe mit echten Bildern (shared/Kartenbild.luau, Attribut „Stoff“). Jedes Teil kommt in eingebautem
-- Material an und bekommt seinen Stoff erst, wenn dessen Farbbild geladen ist. Lädt es nicht, bleibt das Teil, wie es ist – nie steht die aufgehellte Farbe
-- ohne Bild da. „Niedrig“ zeigt keinen Stoff und lädt kein einziges Bild, „Mittel“ nur die der großen Flächen. Umgestellt wird in Häppchen wie beim Bauen
-- (Leistung.bauzeit): Setzen kostet, und auf „Niedrig“ wechselt „Auto“ gerade dann, wenn es ohnehin ruckelt. Größe, Reibung und Treffer sind nicht berührt.
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local KB = require(RS.Shared.Kartenbild)
local StoffDaten = require(RS.Shared.StoffDaten)
local BildLobby = require(RS.Shared.BildLobby)
local Leistung = require(script.Parent.Leistung)

local KS = {}
KS.kaputt = {} :: { [string]: boolean } -- dieses Farbbild gibt es nicht (gelöscht oder gesperrt): nicht noch einmal versuchen
KS.geladen = {} :: { [string]: boolean }
KS.WARTE = 20 -- kam ein Bild nur nicht rechtzeitig, wird es nach so vielen Sekunden noch einmal versucht …
KS.VERSUCHE = 3 -- … aber höchstens so oft je Karte

-- Was sonst noch Stoffe zeigt und nicht zur Karte gehört: Name → Funktion, die die Ordner nennt (RkZier.luau: auch die gerade abgehängten Zellen)
KS.orte = {} :: { [string]: () -> { Instance } }

local karte: Instance? = nil
local naechste: Instance? = nil -- die Karte, die gerade vorgebaut wird, während man noch in der Halle steht: Sie zieht sich schon an
local bild: KB.Bild? = nil
local stufe = 0
local neues = false -- Es kamen Teile oder Bilder dazu: noch einmal durchgehen
local laeuft = false
local verbindung: RBXScriptConnection? = nil
local verbindungVor: RBXScriptConnection? = nil
local laedt: { [string]: boolean } = {}
local runde = 0 -- vergessen() zählt hoch: Was dann noch unterwegs ist, zählt nicht mehr
local versucht: { [string]: { zahl: number, wann: number } } = {}
local gilt: { [string]: boolean } = {} -- was diese Karte auf dieser Stufe zeigen soll

-- Alle Teile durchgehen und zeigen oder verbergen, was nicht stimmt. Kommt unterwegs etwas dazu, gleich noch einmal
local function umstellen()
	if laeuft then return end
	laeuft = true
	task.spawn(function()
		-- Bräche der Durchgang mit einem Fehler ab, bliebe „laeuft“ stehen und keine Karte wechselte je wieder ihr Material
		local ok, fehler = pcall(function()
			local zeit = Leistung.bauzeit(function(): boolean return true end)
			while neues do
				neues = false
				local kt = karte
				local orte = { kt }
				if naechste then table.insert(orte, naechste) end
				for _, n in { "Mauerwerk", "Anbau" } do table.insert(orte, workspace:FindFirstChild(n)) end
				for _, f in KS.orte do for _, o in f() do table.insert(orte, o) end end
				for _, o in orte do
					for i, t in o:GetDescendants() do
						local n = if t:IsA("BasePart") then t:GetAttribute(KB.STOFF) :: string? else nil
						if n then
							local da = t:GetAttribute(KB.ROH) ~= nil
							if KB.erlaubt(n) ~= da then
								if da then KB.verbergen(t :: BasePart) else KB.zeigen(t :: BasePart) end
								zeit.weiter()
							end
						end
						if i % 150 == 0 then zeit.weiter() end
						if karte ~= kt then break end
					end
					if karte ~= kt then break end
				end
				if karte ~= kt then neues = karte ~= nil end
			end
		end)
		if not ok then warn("Kartenstoff: " .. tostring(fehler)) end
		laeuft = false
	end)
end

local function laden(name: string)
	local v, st = StoffDaten.VARIANTEN[name], versucht[name] or { zahl = 0, wann = -math.huge }
	if not v or laedt[name] or KS.geladen[name] or KS.kaputt[name] or not KB.stoffDa(name) then return end
	if st.zahl >= KS.VERSUCHE or os.clock() - st.wann < KS.WARTE then return end
	versucht[name] = { zahl = st.zahl + 1, wann = os.clock() }
	laedt[name] = true
	local meine = runde
	task.spawn(function()
		local farbe = "rbxassetid://" .. (v[3] :: number)
		local stand: Enum.AssetFetchStatus? = nil
		-- alle drei Bilder zusammen: sonst sprängen Relief und Glanz nach. Es zählt nur das Farbbild. Als bloße Nummer meldet Roblox für jedes Bild „Failure“,
		-- auch wenn es da ist (in Studio gemessen, 25.12.) – darum steckt jedes in einem ImageLabel
		local liste: { Instance } = {}
		for i = 3, 5 do
			local b = Instance.new("ImageLabel")
			b.Image = "rbxassetid://" .. (v[i] :: number)
			table.insert(liste, b)
		end
		pcall(function()
			ContentProvider:PreloadAsync(liste, function(id: string, s: Enum.AssetFetchStatus)
				if id == farbe then stand = s end
			end)
		end)
		for _, b in liste do b:Destroy() end
		if meine ~= runde then return end
		laedt[name] = nil
		if stand == Enum.AssetFetchStatus.Success then
			KS.geladen[name] = true
			if gilt[name] then
				KB.erlauben(name, true)
				neues = true
				umstellen()
			end
		elseif stand == Enum.AssetFetchStatus.Failure then
			KS.kaputt[name] = true
		end
	end)
end

-- Karte oder Lobby? Es zählt, wo die Kamera steht: nie beide zugleich, das wären doppelt so viele Bilder im Grafikspeicher
KS.LOBBY_WEIT = 420
local function gezeigt(): Instance?
	local kt, lobby, cam = workspace:FindFirstChild("Karte"), workspace:FindFirstChild("Lobby"), workspace.CurrentCamera
	local boden = lobby and lobby:FindFirstChild("Boden")
	if boden and boden:IsA("BasePart") and cam and (cam.CFrame.Position - boden.Position).Magnitude < KS.LOBBY_WEIT then return lobby end
	return kt
end
function KS.pruefen()
	local kt, s = gezeigt(), Leistung.stufe
	-- Ihre Bilder kamen sonst erst nach dem Start: vier Hänger von 0,1 bis 0,2 Sekunden, mitten in den ersten Schritten (in Studio gemessen, 30.12.)
	local vor = if kt and kt.Name == "Lobby" then Leistung.karte() else nil
	if kt ~= karte or s ~= stufe or vor ~= naechste then
		if vor ~= naechste then
			if verbindungVor then verbindungVor:Disconnect() end
			verbindungVor = if vor then vor.DescendantAdded:Connect(function() neues = true end) else nil
			naechste = vor
		end
		if kt ~= karte then
			table.clear(versucht)
			local v = verbindung
			if v then v:Disconnect() end
			-- die Karte kommt in Stücken an
			-- (Raketenfeld: Bauwerke in „Basen“ tragen keine Zettel. Für jedes neue alle Teile durchzugehen, kostete nur Zeit)
			verbindung = if kt then kt.DescendantAdded:Connect(function(t: Instance)
				local b = kt:FindFirstChild("Basen")
				if not b or not (t == b or t:IsDescendantOf(b)) then neues = true end
			end) else nil
		end
		karte, stufe = kt, s
		bild = if kt and kt.Name == "Lobby" then BildLobby.Lobby else KB.fuer(if kt then kt:GetAttribute("Bild") :: string? else nil)
		for n in gilt do KB.erlauben(n, false) end
		table.clear(gilt)
		local alle = if bild then table.clone(KB.stoffe(bild, s)) else {}
		local bildVor = KB.fuer(if vor then vor:GetAttribute("Bild") :: string? else nil)
		if bildVor then table.move(KB.stoffe(bildVor, s), 1, #KB.stoffe(bildVor, s), #alle + 1, alle) end
		for _, n in alle do
			gilt[n] = true
			if KS.geladen[n] then KB.erlauben(n, true) end
		end
		neues = true
	end
	if not bild then
		-- Karte ohne Bild: Trägt sie trotzdem Zettel (Raketenfeld), könnte sie beim Bauen noch die Stoffe der Karte davor bekommen haben
		if neues and kt then umstellen() else neues = false end
		return
	end
	for n in gilt do laden(n) end
	if neues then umstellen() end
end

-- Lädt gerade nichts und ist nichts mehr umzustellen?
function KS.ruht(): boolean return not laeuft and not neues and next(laedt) == nil end
-- für die Prüfung: alles Gemerkte verwerfen und die Bilder noch einmal laden
function KS.vergessen()
	table.clear(KS.kaputt)
	table.clear(KS.geladen)
	table.clear(versucht)
	table.clear(laedt)
	runde += 1
	for n in gilt do KB.erlauben(n, false) end
	table.clear(gilt)
	karte, stufe, naechste = nil, 0, nil
end

function KS.start()
	local zeit = 0
	RunService.Heartbeat:Connect(function(dt: number)
		zeit += dt
		if zeit < 0.5 then return end
		zeit = 0
		KS.pruefen()
	end)
	Leistung.beiKarte(function() task.defer(KS.pruefen) end)
	KS.pruefen()
end

return KS
