--!strict
-- Grafik-Stufen, damit das Spiel auf schwachen Geräten flüssig bleibt. Alles hier wirkt nur auf dem eigenen Gerät.
--   3 „Hoch“    – alles an
--   2 „Mittel“  – keine Schatten, keine Sonnenstrahlen, keine Lichthöfe (durchsichtige Leuchtschalen), Partikel in der Luft aus
--   1 „Niedrig“ – zusätzlich kein Leuchten (Bloom), kleine Zierteile an Karte, Lobby und Robotern entfernt
-- „Auto“ (Standard) fängt am Handy bei Mittel, sonst bei Hoch an und schaltet herunter, wenn dauerhaft zu wenige Bilder pro Sekunde kommen.
-- Läuft es danach eine Weile ganz flüssig, versucht Auto es mit der nächsten Karte eine Stufe höher (nie höher als am Anfang).
-- Dazwischen gibt es für „Auto“ die weiche Entlastung (L.sparen 0 bis 3): Ruckelt „Hoch“ nur ein wenig, bewegt sich erst weniger, was kaum auffällt.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local L = {}
L.wahl = "auto" -- "auto" | "hoch" | "mittel" | "niedrig"
L.stufe = 3
L.bilder = 60 -- zuletzt gemessene Bilder pro Sekunde
L.geaendert = nil :: ((number) -> ())? -- Rückruf, wenn Auto die Stufe senkt
L.nachLicht = nil :: (() -> ())? -- Rückruf nach jedem Einstellen des Lichts (Kartenlicht.luau legt dort das Licht der Karte darüber)
L.sparen = 0 -- weiche Entlastung zwischen „Hoch“ und „Mittel“, nur bei „Auto“: 0 keine … 3 am meisten (siehe Wächter)
-- Wert je nach Entlastung: ohne, wenig, mehr, am meisten
function L.je(ohne: number, wenig: number, mehr: number, viel: number): number
	local s = L.sparen
	return if s <= 0 then ohne elseif s == 1 then wenig elseif s == 2 then mehr else viel
end

local KLEIN = 3.2 -- feste Zierteile (Karte, Lobby), deren längste Seite kürzer ist, fallen auf „Niedrig“ weg
local RAUM = 0.9 -- Möbel in den eingerichteten Räumen hinter den Fenstern (Raum.luau): Mit KLEIN schwebten dort Tischplatten ohne Beine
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
	if t.Name == "Fassade" and t:GetAttribute("Graffiti") then return false end -- unsichtbarer Träger eines gesprühten Wandbilds (Graffiti.luau): kostet nichts und wird gebraucht, wenn die Grafik wieder höher gestellt wird
	if t.Name == "Lichthof" or t.Name == "PortalStrahl" then return true end -- große, fast durchsichtige Flächen kosten am Handy am meisten
	if t.Name == "Feinheit" then return true end -- Nieten, Gitterstäbe, Farbreste der Lobby-Halle: nur auf „Hoch“ (server/Hallenzeug.luau)
	local g = t.Size
	local eltern = t.Parent
	if L.stufe <= 1 and t.Name == "Innenschmuck" then return true end -- Eckpfosten, Bänder und Bilder außen an den begehbaren Häusern (server/Innenform.luau)
	if L.stufe <= 1 and eltern and (eltern.Name == "Zuschauer" or eltern.Name == "Flieger") then return true end -- sonst schwebten nur ihre Augen herum
	if L.stufe <= 1 and t.Name == "Feder" then return true end -- Kopf, Schwanz und Flügelspitzen der Vögel (Leben.luau)
	if L.stufe <= 1 and t.Name == "Fassade" then return true end -- Bilder an den Wänden: ganz oder gar nicht (ohne kleine und mit leuchtenden Teilen blieben halbe übrig)
	if (t.Name == "Detail" or t.Name == "Fassade") and math.max(g.X, g.Y, g.Z) < 0.75 then return true end -- winzige Einzelheiten der Karten-Details (Schrauben, Lämpchen, Griffe) sieht am Handy niemand; auf „Niedrig“ blieben die leuchtenden bisher stehen
	if L.stufe <= 1 and t.Name == "TruheKlein" then return true end -- kleine Truhe auf der Pass-Treppe: ganz weg, sonst schwebten nur ihre Kristalle
	if L.stufe >= 2 then return false end
	if t.Name == "SkinTeil" or t.Name == "AuraTeil" then return false end -- davon gibt es auf „Niedrig“ nur wenige je Roboter, die sollen auch zu sehen sein (eine Seifenblase fängt winzig an und wächst)
	if t.Material == Enum.Material.Neon then return false end -- Lichter und Leuchtstreifen bleiben (sie geben der Karte ihr Gesicht)
	local hutTeil = t.Parent and t.Parent.Name == "Hut" and tonumber(string.match(t.Name, "^Teil(%d+)$"))
	if hutTeil and hutTeil <= 10 then return false end -- ein Hut behält seine Form; nur die letzten kleinen Verzierungen fallen weg
	if t.Name == "RaumHuelle" then return false end -- Wände, Rahmen und Fensterbänke: Löcher im Haus wären schlimmer als ein paar Teile mehr
	return math.max(g.X, g.Y, g.Z) < (if t.Name == "Raum" then RAUM elseif t.Anchored and not statue(t) then KLEIN else WINZIG)
end

-- Nächste Mauer auf einer Linie. Seit auch Laternen, Baumkronen und Vordächer fest sind (server/Huelle.luau), träfe ein einfacher Strahl ständig etwas
-- Schmales: Die Kamera beim Zuschauen spränge hin und her, und unter jedem Baum klänge es wie in einer Halle. Hier zählen nur richtige Wände und Dächer.
function L.mauer(von: Vector3, weg: Vector3, params: RaycastParams): RaycastResult?
	local ende = von + weg
	for _ = 1, 6 do
		local t = workspace:Raycast(von, ende - von, params)
		if not t or t.Instance.Name ~= "Huelle" then return t end
		von = t.Position + weg.Unit * 0.02 -- weiter im Inneren der Hülle: Ein Strahl trifft das Teil nicht, in dem er beginnt
	end
	return nil
end

-- Gehört das Teil zu Karte, Lobby oder einem Roboter? (Die eigene Waffe in der Kamera und Effekte bleiben unangetastet.)
-- Die Karte, auch wenn sie erst vorgebaut wird (Karten.vorbereiten): Landschaft und Zierde entstehen schon, während der Start herunterläuft
function L.karte(): Instance?
	return workspace:FindFirstChild("Karte") or workspace:FindFirstChild("Vorkarte")
end
-- f(k), sobald eine Karte gilt: neu dazugekommen oder aus der Vorkarte geworden
function L.beiKarte(f: (Instance) -> ())
	workspace.ChildAdded:Connect(function(k: Instance)
		if k.Name == "Karte" then
			f(k)
		elseif k.Name == "Vorkarte" then
			k:GetPropertyChangedSignal("Name"):Connect(function()
				local n: string = k.Name
				if n == "Karte" then f(k) end
			end)
		end
	end)
end
local function imRevier(t: Instance): boolean
	local cam = workspace.CurrentCamera
	if cam and t:IsDescendantOf(cam) then return false end
	local karte, lobby = L.karte(), workspace:FindFirstChild("Lobby")
	if karte and t:IsDescendantOf(karte) then return true end
	if lobby and t:IsDescendantOf(lobby) then return true end
	local m = t:FindFirstAncestorOfClass("Model")
	return m ~= nil and m:FindFirstChildOfClass("Humanoid") ~= nil
end

-- Was nie wegfällt, auch wenn es klein ist und niemand dagegen stößt:
-- „Huelle“: Dieses Teil ist auf der Karte fest (server/Huelle.luau stellt einen unsichtbaren Körper hinein). Es muss zu sehen bleiben, sonst liefe man gegen Luft.
-- „Basis“: Klotz des Raketenkriegs. Basenbild.luau und Feldbild.luau stellen ihr Modell dorthin – ohne ihn wären auf „Niedrig“ alle Schrotthaufen verschwunden
local function bleibt(t: Instance): boolean
	return t:GetAttribute("Huelle") ~= nil or t:GetAttribute("Basis") ~= nil
end

local wartend: { Instance } = {}
-- nur unsichtbar gestellt; „Hoch“ zeigt sie wieder. Keine schwache Tabelle: Roblox vergisst darin auch Teile, die es noch gibt –
-- sie blieben dann bis zur nächsten Karte unsichtbar. Verschwundene räumt der 4-Sekunden-Takt aus.
local verdeckt: { [BasePart]: boolean } = {}
function L.verborgen(t: BasePart): boolean return verdeckt[t] == true end -- hat „Mittel“ es unsichtbar gestellt? (für Kleinkram.luau)
local function pruefen(t: Instance)
	if L.stufe >= 3 then return end
	if t:IsA("ParticleEmitter") then
		if t.Name == "Treiben" or t.Name == "Dampf" then t.Enabled = false end
		return
	end
	if istZier(t) and ueberfluessig(t :: BasePart) and not bleibt(t) then
		local teil = t :: BasePart
		-- „Niedrig“: feste Teile ganz weg (spart auch Speicher). „Mittel“ stellt sie nur unsichtbar, „Hoch“ holt sie so zurück.
		-- Bewegliche immer nur unsichtbar, sonst fiele ab, was an ihnen hängt
		if teil.Anchored and L.stufe <= 1 then table.insert(wartend, teil) else teil.LocalTransparencyModifier = 1; verdeckt[teil] = true end
	end
end

local function allesPruefen()
	for _, name in { "Karte", "Vorkarte", "Lobby" } do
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

-- Wolken nur am Tag (nachts hat der Server sie aus) und nicht auf „Niedrig“. Kartenlicht.luau ruft das auf, sobald es die Uhr gestellt hat
function L.wolken()
	local wolken = workspace.Terrain:FindFirstChildOfClass("Clouds")
	if not wolken then return end
	local an = L.stufe >= 2 and Lighting.ClockTime > 6 and Lighting.ClockTime < 18
	if wolken.Enabled ~= an then wolken.Enabled = an end
end

local function licht()
	Lighting.GlobalShadows = L.stufe >= 3
	-- Die Lichtart („Realistic“) steht in default.project.json: Skripte dürfen sie nur lesen. Auf schwachen Geräten senkt Roblox ihre Güte von selbst.
	for _, e in Lighting:GetChildren() do
		if e:IsA("SunRaysEffect") then
			e.Enabled = L.stufe >= 3 and e.Intensity > 0
		elseif e:IsA("BloomEffect") then
			e.Enabled = L.stufe >= 2
		end
	end
	if L.nachLicht then L.nachLicht() end
	L.wolken() -- danach: Das Bild der Karte kann aus der Nacht einen Tag machen
end

local happenNeu: () -> () -- weiter unten
local function setzen(stufe: number)
	local runter = stufe < L.stufe
	L.stufe = stufe
	if stufe < 3 or L.wahl ~= "auto" then L.sparen = 0 end -- von Hand gewählt bleibt „Hoch“ ganz „Hoch“
	happenNeu()
	licht()
	if runter then
		allesPruefen()
	else
		table.clear(wartend) -- was noch nicht weg ist, darf bleiben
		if stufe >= 3 then
			for _, name in { "Karte", "Vorkarte", "Lobby" } do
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

-- ---------- Bauen in Häppchen ----------
-- Landschaft, Zierwerk und Mauerwerk baut jeder Rechner selbst (Ferne, Zierwerk, Mauerwerk). Zusammen rechnen sie je Bild nur so lange, wie neben dem
-- Spiel Platz ist: L.HAPPEN, geteilt durch alle, die gerade bauen. Am Handy wartet jedes Bild auf den Bildschirm: Passt der Bau nicht mehr hinein, fällt
-- es gleich von 60 auf 30. Dann werden die Häppchen kleiner. Hilft das 150 Bilder lang nicht, braucht das Spiel selbst so lange, und im doppelt langen
-- Bild ist Platz für größere.
L.HAPPEN = { 0.001, 0.004, 0.004 } -- Rechenzeit je Bild (Niedrig, Mittel, Hoch)
L.bau = 0 -- so viele Sekunden wurde in diesem Bild schon gebaut: Das spricht nicht gegen das Gerät (siehe Wächter)
local voll, happen, zuLang, knapp = L.HAPPEN[3], L.HAPPEN[3], 1 / 40, 0
local bauer: { [any]: number } = {} -- wer gerade baut, und in welchem Bild er zuletzt Pause gemacht hat
local bildNr, bauende = 0, 0
function happenNeu()
	voll = L.HAPPEN[math.clamp(L.stufe, 1, 3)]
	happen, zuLang, knapp = voll, 1 / 40, 0
end
local FEIN = 1 / 52
local function happenPassen(dt: number)
	bildNr += 1
	bauende = 0
	for b, n in bauer do
		if bildNr - n > 2 then bauer[b] = nil else bauende += 1 end
	end
	if L.bau <= 0 then return end
	if dt < (if zuLang > 1 / 39 then zuLang else FEIN) then
		happen, knapp = math.min(voll, happen * 1.01), 0
	elseif dt < zuLang then -- noch nicht langsam, aber auch nicht mehr flüssig: etwas kleinere Häppchen, der Bau dauert dafür länger
		happen, knapp = math.max(math.min(voll, 0.002), happen * 0.9), 0
	else
		happen, knapp = math.max(0.0012, happen * 0.7), knapp + 1
		if knapp > 150 then voll, happen, zuLang, knapp = 0.009, 0.009, 0.045, 0 end
	end
end
export type Bauzeit = { weiter: () -> boolean, warten: (f: () -> ()) -> (), sekunden: () -> number }
-- gilt(): Wird dieser Bau noch gebraucht? weiter() nach jedem Stück fragen – es wartet, wenn das Bild voll ist, und gibt false zurück, wenn Schluss ist.
-- warten(f): auf etwas anderes warten (f darf dauern), ohne dass es als Rechenzeit zählt.
function L.bauzeit(gilt: () -> boolean): Bauzeit
	local ich: any = {}
	local t0, gerechnet = os.clock(), 0
	return {
		weiter = function(): boolean
			local dt = os.clock() - t0
			if dt > happen / math.max(1, bauende) then
				gerechnet += dt
				L.bau += dt
				bauer[ich] = bildNr
				task.wait()
				t0 = os.clock()
			end
			return gilt()
		end,
		warten = function(f: () -> ())
			gerechnet += os.clock() - t0
			f()
			t0 = os.clock()
		end,
		sekunden = function(): number return gerechnet + os.clock() - t0 end,
	}
end

-- ---------- Wächter für „Auto“ ----------
-- Er misst in Fenstern von 4 Sekunden und fragt: Waren mehr als die Hälfte der Bilder langsamer als 1/40 Sekunde? Früher zählte der Durchschnitt – da machte ein
-- einziger langer Hänger (neue Karte, Fenster im Hintergrund) aus einem schnellen Rechner einen langsamen, und hinauf ging es nie wieder.
local LANGSAM = 1 / 40
L.RUHE_KARTE = 8 -- so viele Sekunden nach einer neuen Karte zählen nicht
L.GUT = 45 -- so lange muss es am Stück ganz flüssig laufen, bevor Auto es eine Stufe höher versucht
L.PROBE = 75 -- fällt es binnen dieser Zeit wieder, bleibt diese Stufe aus, bis das Spiel neu startet
L.MERKEN = 1200 -- dasselbe, wenn es binnen 20 Minuten zweimal von derselben Stufe hinunterging (zu viel erst spät im Match)
local zeit, bilder, langsam = 0, 0, 0
-- 30-Hz-Bildschirm (oder ein Handy, das fest auf 30 Bilder gedrosselt ist): Jedes Bild dauert genau 1/30 Sekunde, auf jeder Stufe. Dann hilft Senken nichts.
local im30er = 0 -- so viele Bilder dieses Fensters im 30er-Takt
local gesenktIm30er = false -- lief es schon beim Senken so gleichmäßig?
local fest30 = false -- auch auf „Niedrig“ blieb es dabei: An der Grafik liegt es nicht
local schlecht, gut, ruhe = 0, 0, 10
local decke = 3 -- höher geht Auto nicht
local probe = 0 -- Restzeit des Versuchs
local takt = 0 -- gezählte Fenster von 4 Sekunden
local gesenkt: { [number]: number } = {} -- in welchem Fenster es zuletzt von dieser Stufe hinunterging
local imHintergrund = false
-- Weiche Entlastung: Unter rund 52 Bildern, oder wenn viele Bilder länger als 1/45 Sekunde brauchen, geht es in kleinen Schritten hinunter (L.sparen) –
-- hinauf nur mit einer neuen Karte, wenn es lange ganz flüssig lief. So springt im Match nichts hin und her.
local UNRUHIG = 1 / 45
L.FLUESSIG = 52
L.ZAEH = 45 -- hilft auch die größte Entlastung nicht über so viele Bilder, kommt nach 20 Sekunden doch „Mittel“
local unruhig, im50er, bauBilder = 0, 0, 0 -- Bilder dieses Fensters: zu lang; im Takt eines 50-Hz-Bildschirms; mit Bauarbeit
local holprig, zaeh = 0, 0 -- so viele Fenster hintereinander
local sparMin = 0 -- weniger Entlastung versucht Auto nicht mehr
local sparProbe = 0 -- Restzeit des Versuchs mit weniger
local gespart: { [number]: number } = {} -- in welchem Fenster dieser Schritt zuletzt nötig wurde
local function mehrSparen(bis: number)
	if L.sparen >= bis then return end
	local vorher = gespart[L.sparen]
	gespart[L.sparen] = takt
	if sparProbe > 0 or vorher and (takt - vorher) * 4 < L.MERKEN then sparMin = math.max(sparMin, L.sparen + 1) end
	L.sparen, sparProbe = bis, 0
end
local function sparenNeu()
	L.sparen, holprig, zaeh, sparMin, sparProbe = 0, 0, 0, 0, 0
	table.clear(gespart)
end
-- Gibt true zurück, wenn auch die größte Entlastung nicht reicht
local function entlasten(traege: number, gleich: boolean): boolean
	if sparProbe > 0 then sparProbe -= 4 end
	if traege > 0.5 then
		mehrSparen(3) -- sehr langsam: gleich alles; bleibt es im nächsten Fenster dabei, kommt „Mittel“
		return false
	end
	local n = math.max(1, bilder)
	-- Bildschirm mit festem Takt (30 oder 50 Hz) oder noch im Bau: sagt nichts über das Spiel
	if (fest30 and gleich) or im50er / n > 0.9 or bauBilder / n > 0.25 then
		holprig, zaeh = 0, 0
		return false
	end
	local schwer = unruhig / n > 0.25
	holprig = if schwer then holprig + 2 elseif L.bilder < L.FLUESSIG or unruhig / n > 0.1 then holprig + 1 else 0
	if L.sparen >= 3 then
		zaeh = if L.bilder < L.ZAEH then zaeh + 1 else 0
		return zaeh >= 5
	end
	if holprig >= 2 then
		mehrSparen(L.sparen + 1)
		holprig, ruhe = 0, math.max(ruhe, 4) -- erst wirken lassen
	end
	return false
end
-- Wer in Roblox selbst die Grafik von Hand gestellt hat (1 bis 10), weiß, was sein Gerät schafft: Danach richtet sich die erste Stufe und wie hoch „Auto“ gehen darf.
-- Steht sie dort auf „Automatisch“ (0), entscheidet das Gerät: Handy und Tablet fangen mit „Mittel“ an, alle anderen mit „Hoch“.
function L.robloxStufe(): number
	local gut, n = pcall(function(): number return (UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value end)
	return if gut and type(n) == "number" then n else 0
end
local function anfang(): number
	local geraet = if UIS.TouchEnabled and not UIS.MouseEnabled then 2 else 3
	local n = L.robloxStufe()
	if n <= 0 then return geraet end
	return if n <= 2 then 1 elseif n <= 4 then math.min(geraet, 2) else geraet
end
local function waechterNeu()
	schlecht, gut, ruhe, probe, decke = 0, 0, math.max(ruhe, 8), 0, anfang()
	gesenktIm30er, fest30 = false, false
	sparenNeu()
end
local function neueKarte()
	ruhe = math.max(ruhe, L.RUHE_KARTE)
	happenNeu()
	holprig, zaeh = 0, 0
	if L.wahl == "auto" and L.stufe < decke and gut >= L.GUT then
		gut, schlecht, probe = 0, 0, L.PROBE
		setzen(L.stufe + 1)
		if L.stufe >= 3 then L.sparen = 3 end -- vorsichtig zurück nach „Hoch“
	elseif L.sparen > sparMin and gut >= L.GUT then
		gut, sparProbe = 0, L.PROBE
		L.sparen -= 1
	end
end
local function fenster()
	takt += 1
	local gleich = im30er / math.max(1, bilder) > 0.9
	if L.bilder > 36 then -- es geht doch schneller (Lobby, leichte Karte): Ein schwaches Gerät, das auf den Bildschirm wartet, zeigt bei Last auch genau 30
		if fest30 then gut = 0 end
		gesenktIm30er, fest30 = false, false
	end
	local traege = if fest30 and gleich then 0 else langsam / math.max(1, bilder)
	local fluessig = (L.bilder >= 56 or fest30 and gleich) and traege < 0.05
	if ruhe > 0 then
		ruhe -= 4 -- Laden, neue Karte: zählt nicht
		return
	end
	if imHintergrund or L.wahl ~= "auto" then return end
	if probe > 0 then probe -= 4 end
	gut = if fluessig then gut + 4 elseif traege > 0.2 then 0 else gut
	if L.stufe <= 1 then
		if gleich and gesenktIm30er then fest30 = true end
		return
	end
	-- Zwei Fenster hintereinander: eine Stufe runter
	schlecht = if traege > 0.5 then schlecht + 1 else 0
	local reichtNicht = L.stufe >= 3 and entlasten(traege, gleich)
	if schlecht < 2 and not reichtNicht then return end
	local vorher = gesenkt[L.stufe]
	gesenkt[L.stufe] = takt
	if probe > 0 or vorher and (takt - vorher) * 4 < L.MERKEN then decke = L.stufe - 1 end -- der Versuch ist gescheitert
	schlecht, gut, ruhe, probe = 0, 0, 8, 0
	gesenktIm30er = gleich
	setzen(L.stufe - 1)
	if L.geaendert then L.geaendert(L.stufe) end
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
	table.clear(gesenkt)
	waechterNeu()
	if L.wahl == "auto" then
		setzen(anfang()) -- der Wächter stellt auf schwachen Geräten von selbst wieder herunter
	else
		setzen(if L.wahl == "hoch" then 3 elseif L.wahl == "mittel" then 2 else 1)
	end
end

function L.start()
	decke = anfang()
	setzen(decke)
	L.beiKarte(neueKarte)
	UIS.WindowFocusReleased:Connect(function() imHintergrund = true end)
	UIS.WindowFocused:Connect(function()
		imHintergrund = false
		ruhe = math.max(ruhe, 4)
	end)
	workspace.DescendantAdded:Connect(function(t: Instance)
		if L.stufe >= 3 then return end
		-- Auf „Mittel“ (Standard am Handy) geht es nur um Lichthöfe und Luft-Partikel: alles andere gar nicht erst nachschlagen
		if L.stufe == 2 and t.Name ~= "Lichthof" and t.Name ~= "PortalStrahl" and t.Name ~= "Treiben" and t.Name ~= "Dampf" and t.Name ~= "Detail" and t.Name ~= "Fassade" and t.Name ~= "Feinheit" then return end
		if (t:IsA("BasePart") or t:IsA("ParticleEmitter")) and imRevier(t) then pruefen(t) end
	end)
	-- Aufräumen in kleinen Happen (höchstens 150 Teile je Bild), damit das Entfernen selbst nicht ruckelt
	RunService.Heartbeat:Connect(function(dt: number)
		local n = #wartend
		for i = n, math.max(1, n - 149), -1 do
			local t = wartend[i]
			wartend[i] = nil
			if t.Parent and not bleibt(t) and not traegtSchrift(t) then t:Destroy() end
		end
		zeit += dt
		bilder += 1
		if math.abs(dt - 1 / 30) < 0.003 then im30er += 1 end
		if dt - L.bau > LANGSAM then langsam += 1 end
		if dt - L.bau > UNRUHIG then unruhig += 1 end
		if math.abs(dt - 1 / 50) < 0.0012 then im50er += 1 end
		if L.bau > 0 then bauBilder += 1 end
		happenPassen(dt)
		L.bau = 0
		if zeit < 4 then return end
		L.bilder = bilder / zeit
		fenster()
		zeit, bilder, langsam, im30er = 0, 0, 0, 0
		unruhig, im50er, bauBilder = 0, 0, 0
		licht() -- der Server setzt das Licht bei jeder neuen Karte neu: eigene Stufe wieder drüberlegen
		for t in verdeckt do
			if not t:IsDescendantOf(workspace) then verdeckt[t] = nil end
		end
	end)
end

return L
