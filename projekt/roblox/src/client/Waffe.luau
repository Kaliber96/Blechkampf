--!strict
-- Waffe in der Ich-Sicht: Modell vor der Kamera, Schießen, Zielen, Nachladen, Leuchtspuren, Mündungsfeuer, Töne.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local D: any = require(RS.Shared.Daten)
local Bau = require(RS.Shared.Bau)
local R = require(RS.Shared.Regeln)
local RD: any = require(RS.Shared.RaketenDaten)
local Netz = require(RS.Shared.Netz)
local Sprache = require(RS.Shared.Sprache)
local Leistung = require(script.Parent.Leistung)

local W = {}
local spieler = Players.LocalPlayer
local Schuss = Netz.holen("Schuss")
local Aktion = Netz.holen("Aktion")

W.wi = 1
W.w = nil :: any -- Werte der Waffe vom Server
W.ammo = 0
W.laedt = false
W.zielt = false
W.adsT = 0 -- 0 Hüfte … 1 Visier
W.fern = false -- gehaltene Waffe hat ein Zielfernrohr
W.feuert = false
W.modell = nil :: Model?
W.rueckstoss = 0
W.kick = 0
W.ruetteln = 0 -- Bildrütteln nach schweren Schüssen
W.duckt = false
W.zusatz = nil :: string?
local ladenBis = 0
local letzterSchuss = 0
local wackeln = 0

-- Töne: Roblox bringt ein paar einfache Geräusche mit. Sie sind Platzhalter – eigene Töne lädt man später in Roblox Studio hoch.
-- Töne (seit R-0.8): Liegt in ReplicatedStorage/Toene ein Sound mit dem passenden Namen (Dateien aus toene/Blechduell-Toene.zip,
-- die echten Geräusche des Browser-Spiels), wird er gespielt. Sonst der Ersatz: ein Roblox-Standardton in passender Tonhöhe.
local TON: { [string]: string } = {
	schuss = "rbxasset://sounds/snap.mp3", schwer = "rbxasset://sounds/collide.wav", laden = "rbxasset://sounds/switch.wav", leer = "rbxasset://sounds/clickfast.wav",
	treffer = "rbxasset://sounds/electronicpingshort.wav", knall = "rbxasset://sounds/Rocket shot.wav", tot = "rbxasset://sounds/uuhhh.mp3", knopf = "rbxasset://sounds/button.wav",
}
-- Name → { Ersatzton, Tonhöhe, Lautstärke-Faktor }
local ERSATZ: { [string]: { any } } = {
	schuss_blaster = { "schuss", 1.5 }, schuss_pistol = { "schuss", 1.25 }, schuss_smg = { "schuss", 1.6 }, schuss_shotgun = { "schwer", 0.6 }, schuss_rifle = { "schuss", 0.95 },
	schuss_m4 = { "schuss", 1.1 }, schuss_deagle = { "schwer", 0.75 }, schuss_sniper = { "schwer", 0.5 }, schuss_lmg = { "schuss", 0.9 }, schuss_rpg = { "schwer", 0.5 },
	treffer = { "treffer", 1.2 }, kopftreffer = { "treffer", 1.6 }, abschuss = { "treffer", 0.7 }, zerstoert = { "tot", 0.8 }, schaden = { "schwer", 1.4, 0.6 },
	knall = { "knall", 0.8 }, laden = { "laden", 0.8 }, geladen = { "laden", 1.3 }, leer = { "leer", 1 }, knopf = { "knopf", 1.2 },
	sieg = { "knopf", 1.6 }, niederlage = { "tot", 0.6 }, zaehler = { "knopf", 0.9 }, los = { "knopf", 1.8 }, coin = { "knopf", 1.5 }, level = { "knopf", 1.7 },
	kiste = { "knall", 1.4, 0.6 }, einschlag = { "leer", 0.7 }, sprung = { "laden", 1.6, 0.5 }, landung = { "schwer", 1.2, 0.4 }, schild = { "treffer", 0.6 },
	rk_einschlag = { "knall", 0.6 }, rk_alarm = { "treffer", 0.5 }, rk_bau = { "laden", 0.6 }, zombie_tot = { "tot", 1.2 },
}
W.TON_NAMEN = ERSATZ
-- Waffenmodell → Schussgeräusch (wie im Browser-Spiel: AK klingt wie „rifle“, Jagdgewehr wie „sniper“)
local SCHUSS: { [string]: string } = { blaster = "blaster", pistol = "pistol", smg = "smg", shotgun = "shotgun", ak = "rifle", m4 = "m4", deagle = "deagle", sniper = "sniper", lmg = "lmg", rpg = "rpg", jagd = "sniper" }
local toene: { [string]: Sound } = {}
for name, id in TON do
	local s = Instance.new("Sound")
	s.Name = name
	s.SoundId = id
	s.Volume = 0.5
	s.Parent = SoundService
	toene[name] = s
end

-- Sucht den hochgeladenen Ton (in jedem Ordner „Toene“ in ReplicatedStorage; ohne Ton-Nummer zählt er nicht)
local gefunden: { [string]: Sound } = {} -- einmal gefunden, gemerkt (sonst liefe jeder Ton über alle Ordner)
local function echt(name: string): Sound?
	local g = gefunden[name]
	if g and g.Parent then return g end
	for _, o in RS:GetChildren() do
		if o.Name == "Toene" then
			local s = o:FindFirstChild(name)
			if s and s:IsA("Sound") and s.SoundId ~= "" then
				gefunden[name] = s
				return s
			end
		end
	end
	return nil
end
W.tonEcht = echt

-- name: einer aus ERSATZ. tempo wirkt nur auf den Ersatzton (echte Töne haben ihre Tonhöhe schon). Gibt zurück, was gespielt wurde (für Tests).
local laufend = 0 -- Töne, die gerade klingen
function W.tonZahl(): number return laufend end -- für die Prüfungen
-- Stimmen reihum statt bei jedem Ton eine neue Kopie: Ein Schrotschuss mit acht Treffern ließ sonst neun Töne auf einmal entstehen,
-- im Gefecht lagen 60–90 davon herum. Je Name bis zu 8 Stimmen für Schüsse, 4 für alles andere; die älteste fängt von vorn an.
local stimmen: { [string]: { quelle: Sound, liste: { Sound }, nr: number } } = {}
-- Töne mit Ort (Schüsse und Explosionen der anderen): Jede Stimme hängt an einem eigenen Ankerpunkt in der Welt. Roblox macht den Ton
-- dann von selbst leiser, je weiter er weg ist, und legt ihn auf das richtige Ohr – man hört, woher geschossen wird.
-- Alle Ankerpunkte sitzen an einem einzigen unsichtbaren Klotz im Nullpunkt (ein Punkt ist viel billiger als ein eigener Klotz je Ton).
W.TON_WEIT = 140 -- so weit hört man einen Schuss (Studs)
local KURZ: { [string]: boolean } = { treffer = true, kopftreffer = true, einschlag = true, schaden = true, schild = true, leer = true }
W.EINSCHLAG_WEIT = 40 -- so weit hört man eine Kugel einschlagen
W.SCHILD_WEIT = 100 -- so weit hört man das Schild eines anderen zerspringen
local tonKlotz: Part? = nil
local function tonAnker(): Attachment
	local k = tonKlotz
	if not k or not k.Parent then
		local neu = Instance.new("Part")
		neu.Name = "TonAnker"
		neu.Anchored, neu.CanCollide, neu.CanQuery, neu.CanTouch = true, false, false, false
		neu.Transparency = 1
		neu.Size = Vector3.new(1, 1, 1)
		neu.CFrame = CFrame.new(0, 0, 0)
		neu.Parent = workspace:FindFirstChild("Effekte") or workspace
		tonKlotz = neu
		k = neu
	end
	local a = Instance.new("Attachment")
	a.Name = "Ton"
	a.Parent = k
	return a
end
-- ort: Stelle in der Welt, von der der Ton kommt; weit: so weit ist er zu hören (sonst W.TON_WEIT). Ohne ort klingt er überall gleich (eigene Töne).
function W.ton(name: string, tempo: number?, laut: number?, ort: Vector3?, weit: number?): Sound?
	local schuss = string.sub(name, 1, 7) == "schuss_"
	-- Wie laut kommt er beim Spieler an? (Mit Ort rechnet Roblox das beim Abspielen selbst; hier nur, um unhörbare Töne zu sparen.)
	local hoerbar = laut or 0.5
	local reich = weit or W.TON_WEIT
	if ort then
		local cam = workspace.CurrentCamera
		local nah = if cam then math.clamp(1 - (cam.CFrame.Position - ort).Magnitude / reich, 0, 1) else 0.5
		if nah <= 0.05 then return nil end
		hoerbar *= nah
	end
	-- Im dichten Gefecht (viele Schüsse gleichzeitig) fallen leise (ferne) Schüsse weg: man hört sie ohnehin nicht, sie kosten aber Leistung
	-- (Schwelle 0,15: Schüsse der anderen kommen mit 0,35 an – nahe bleiben also hörbar, erst ab etwa 80 Studs fallen sie weg.)
	if schuss and laufend >= 16 and hoerbar < 0.15 then return nil end
	local s = echt(name)
	local t, l = 1, laut or 0.5
	if s then
		l *= 2 -- die Dateien sind leiser ausgesteuert als die Roblox-Standardtöne
	else
		local e = ERSATZ[name]
		s = toene[if e then e[1] else name]
		if not s then return nil end
		t = (if e then e[2] else 1) * (tempo or 1)
		l *= if e and e[3] then e[3] else 1
	end
	local quelle = s :: Sound
	local fach = if ort then name .. "@" else name -- Töne mit Ort haben eigene Stimmen (sie hängen an Ankerpunkten, die anderen am Tondienst)
	local v = stimmen[fach]
	if not v or v.quelle ~= quelle then
		-- anderer Ursprung (z. B. ein hochgeladener Ton ist dazugekommen): alte Stimmen weg
		if v then
			for _, alt in v.liste do
				local anker = alt.Parent
				alt:Destroy()
				if anker and anker:IsA("Attachment") then anker:Destroy() end
			end
		end
		v = { quelle = quelle, liste = {}, nr = 0 }
		stimmen[fach] = v
	end
	local v1 = v :: { quelle: Sound, liste: { Sound }, nr: number }
	local hoechstens = if schuss then 8 else 4
	v1.nr = v1.nr % hoechstens + 1
	local k = v1.liste[v1.nr]
	if not k or not k.Parent or (ort ~= nil and not k.Parent.Parent) then
		if k then k:Destroy() end
		k = quelle:Clone()
		k.Name = name
		if ort then
			k.RollOffMode = Enum.RollOffMode.Linear -- gleichmäßig leiser bis zur Hörweite, wie bisher von Hand gerechnet
			k.RollOffMinDistance = 6
			k.Parent = tonAnker()
		else
			k.Parent = SoundService
		end
		v1.liste[v1.nr] = k
	end
	if ort then
		local anker = k.Parent
		if anker and anker:IsA("Attachment") then anker.Position = ort end -- der Klotz liegt im Nullpunkt: Lage am Klotz = Lage in der Welt
		k.RollOffMaxDistance = reich
	end
	k.PlaybackSpeed = t
	k.Volume = math.clamp(l, 0, 3)
	k.TimePosition = 0
	k:Play()
	-- Wie lange zählt der Ton als „läuft“? Kurze Klicks (Treffer, Einschlag) nur kurz – sonst hielten sie den Zähler im Gefecht
	-- dauernd über der Grenze, und genau dann fielen die fernen Schüsse weg.
	local dauer = if schuss then 1.6 elseif KURZ[name] then 0.6 else 4
	laufend += 1
	task.delay(dauer, function() laufend -= 1 end)
	return k
end

-- Schuss der Waffe Nr. wi (eigener oder fremder)
function W.schussTon(wi: number?, laut: number, ort: Vector3?): Sound?
	local w = D.WAFFEN[wi or 1]
	return W.ton("schuss_" .. (SCHUSS[if w then w.m else "blaster"] or "blaster"), 0.95 + math.random() * 0.1, laut, ort)
end

local function effekte(): Instance
	return workspace:FindFirstChild("Effekte") or workspace
end

-- Schadenszahl, die am Treffpunkt aufsteigt (weiß, bei Kopfschuss gold mit Ausrufezeichen) – wie im Browser-Spiel
-- Die Zahlen kommen aus einem Vorrat (wie Spuren und Funken): Anker, Schild und Schrift bleiben nach dem Verblassen liegen
-- und werden beim nächsten Treffer wieder benutzt – ein Dauerfeuer-Treffer baute sonst jedes Mal drei neue Dinge.
local ZAHL_VORRAT = 24
local zahlFrei: { { anker: Part, schild: BillboardGui, text: TextLabel } } = {}
function W.zahl(pos: Vector3, schaden: number, krit: boolean)
	local alt = table.remove(zahlFrei)
	local z1: { anker: Part, schild: BillboardGui, text: TextLabel }
	if alt and alt.anker.Parent then
		z1 = alt
	else
		local anker = Instance.new("Part")
		anker.Name = "Zahl"
		anker.Anchored = true
		anker.CanCollide = false
		anker.CanQuery = false
		anker.CanTouch = false
		anker.Transparency = 1
		anker.Size = Vector3.new(0.2, 0.2, 0.2)
		local b = Instance.new("BillboardGui")
		b.Size = UDim2.fromOffset(110, 40)
		b.AlwaysOnTop = true
		b.LightInfluence = 0
		b.MaxDistance = 220
		b.Parent = anker
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.GothamBold
		t.Parent = b
		anker.Parent = effekte()
		z1 = { anker = anker, schild = b, text = t }
	end
	local anker, t = z1.anker, z1.text
	anker.Position = pos + Vector3.new((math.random() - 0.5) * 0.8, 1.6, (math.random() - 0.5) * 0.8)
	t.Text = tostring(math.floor(schaden + 0.5)) .. (if krit then "!" else "")
	t.TextSize = if krit then 30 else 23
	t.TextColor3 = if krit then Color3.fromRGB(255, 194, 58) else Color3.new(1, 1, 1)
	t.TextTransparency = 0
	t.TextStrokeTransparency = 0.3
	z1.schild.Enabled = true
	TweenService:Create(anker, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = anker.Position + Vector3.new(0, 2.4, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(0.8, function()
		if not anker.Parent then return end
		if #zahlFrei < ZAHL_VORRAT then
			z1.schild.Enabled = false
			table.insert(zahlFrei, z1)
		else
			anker:Destroy()
		end
	end)
end

-- Schwebendes Wort am Treffpunkt (Ausgewichen, Schild, Phönix, Gelähmt)
function W.wort(pos: Vector3, was: string, farbe: Color3?)
	local anker = Instance.new("Part")
	anker.Anchored = true
	anker.CanCollide = false
	anker.CanQuery = false
	anker.Transparency = 1
	anker.Size = Vector3.new(0.2, 0.2, 0.2)
	anker.Position = pos + Vector3.new(0, 2.6, 0)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(200, 36)
	b.AlwaysOnTop = true
	b.LightInfluence = 0
	b.MaxDistance = 220
	b.Parent = anker
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.GothamBold
	t.Text = Sprache.t(was)
	t.TextSize = 20
	t.TextColor3 = farbe or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0.3
	t.Parent = b
	anker.Parent = effekte()
	TweenService:Create(anker, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = anker.Position + Vector3.new(0, 2, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	Debris:AddItem(anker, 1)
end

-- Granate des Granatwerfers: fliegt im Bogen zum Ziel (die Explosion meldet der Server danach)
function W.granate(von: Vector3, nach: Vector3, sek: number)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Shape = Enum.PartType.Ball
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(180, 107, 255)
	p.Size = Vector3.new(0.9, 0.9, 0.9)
	p.Position = von
	p.Parent = effekte()
	local t0 = os.clock()
	local lauf: RBXScriptConnection
	lauf = game:GetService("RunService").Heartbeat:Connect(function()
		local f = math.clamp((os.clock() - t0) / sek, 0, 1)
		if f >= 1 or not p.Parent then
			lauf:Disconnect()
			p:Destroy()
			return
		end
		p.Position = von:Lerp(nach, f) + Vector3.new(0, math.sin(f * math.pi) * 7, 0)
	end)
end

-- Leuchtspur von a nach b
-- Spuren und Funken kommen aus einem Vorrat: Nach dem Verblassen bleibt das Teil unsichtbar liegen und wird beim
-- nächsten Schuss wieder benutzt. Vorher entstand je Kugel ein neues Teil und wurde gleich wieder gelöscht –
-- bei Dauerfeuer von zwölf Robotern über hundert Teile in der Sekunde.
local VORRAT = 48
local spurFrei: { Part } = {}
local funkeFrei: { Part } = {}
local splitterFrei: { Part } = {}
local function ausVorrat(frei: { Part }, kugel: boolean): Part
	local p = table.remove(frei)
	if p and p.Parent then return p end
	local n = Instance.new("Part")
	n.Name = if kugel then "Funke" else "Spur"
	n.Anchored = true
	n.CanCollide = false
	n.CanQuery = false
	n.CanTouch = false
	n.CastShadow = false
	if kugel then n.Shape = Enum.PartType.Ball end
	n.Material = Enum.Material.Neon
	n.Parent = effekte()
	return n
end
local function zurueck(frei: { Part }, p: Part, sek: number)
	task.delay(sek, function()
		if not p.Parent then return end
		if #frei < VORRAT then
			p.Transparency = 1
			table.insert(frei, p)
		else
			p:Destroy()
		end
	end)
end

function W.spur(a: Vector3, b: Vector3, farbe: Color3?)
	local l = (b - a).Magnitude
	if l < 0.5 then return end
	local p = ausVorrat(spurFrei, false)
	p.Color = farbe or Color3.fromRGB(255, 226, 140)
	p.Transparency = 0
	p.Size = Vector3.new(0.07, 0.07, l)
	p.CFrame = CFrame.lookAt(a, b) * CFrame.new(0, 0, -l / 2)
	TweenService:Create(p, TweenInfo.new(0.12), { Transparency = 1, Size = Vector3.new(0.02, 0.02, l) }):Play()
	zurueck(spurFrei, p, 0.15)
end

-- Funken am Einschlag
function W.funken(pos: Vector3, farbe: Color3?, gross: number?)
	local p = ausVorrat(funkeFrei, true)
	p.Color = farbe or Color3.fromRGB(255, 200, 90)
	local g = gross or 0.5
	p.Transparency = 0
	p.Size = Vector3.new(g, g, g)
	p.Position = pos
	TweenService:Create(p, TweenInfo.new(0.18), { Transparency = 1, Size = Vector3.new(g * 2.4, g * 2.4, g * 2.4) }):Play()
	zurueck(funkeFrei, p, 0.2)
end

-- Kurzes Aufblitzen (Mündungsfeuer, Zerstörung): beleuchtet die Umgebung einen Augenblick
-- Vier Lampen reihum statt bei jedem Schuss eine neue: neue Lichter sind für die Grafik das Teuerste am Schuss
local blitze: { { teil: Part, licht: PointLight } } = {}
local blitzNr = 0
function W.blitzlicht(pos: Vector3, farbe: Color3?, weit: number?, dauer: number?)
	if Leistung.stufe <= 1 then return end
	blitzNr = blitzNr % 4 + 1
	local b = blitze[blitzNr]
	if not b or not b.teil.Parent then
		local p = Instance.new("Part")
		p.Name = "Blitzlicht"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = Vector3.new(0.2, 0.2, 0.2)
		local l = Instance.new("PointLight")
		l.Shadows = false
		l.Parent = p
		p.Parent = effekte()
		b = { teil = p, licht = l }
		blitze[blitzNr] = b
	end
	b.teil.Position = pos
	b.licht.Color = farbe or Color3.fromRGB(255, 214, 140)
	b.licht.Range = weit or 12
	b.licht.Brightness = 3
	TweenService:Create(b.licht, TweenInfo.new(dauer or 0.07), { Brightness = 0 }):Play()
end

-- Kleine glühende Splitter, die vom Einschlag wegspritzen
function W.splitter(pos: Vector3, farbe: Color3?, anzahl: number?)
	if Leistung.stufe <= 1 then return end
	local n = anzahl or 3
	if Leistung.stufe == 2 then n = math.ceil(n / 2) end
	for _ = 1, n do
		-- aus dem Vorrat (siehe Spuren und Funken): Ein Schrotschuss ließ sonst bis zu 16 neue Teile entstehen und wieder verschwinden
		local alt = table.remove(splitterFrei)
		local p: Part
		if alt and alt.Parent then
			p = alt
		else
			p = Instance.new("Part")
			p.Name = "Splitter"
			p.Size = Vector3.new(0.12, 0.12, 0.3)
			p.Material = Enum.Material.Neon
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CastShadow = false
			p.Parent = effekte()
		end
		p.Color = farbe or Color3.fromRGB(255, 190, 90)
		p.Transparency = 0
		p.Anchored = false
		p.CFrame = CFrame.new(pos)
		p.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 26, 6 + math.random() * 14, (math.random() - 0.5) * 26)
		task.delay(0.45, function()
			if not p.Parent then return end
			p.Anchored = true -- liegt still, bis er wieder gebraucht wird
			if #splitterFrei < VORRAT then
				p.Transparency = 1
				table.insert(splitterFrei, p)
			else
				p:Destroy()
			end
		end)
	end
end

-- Flacher Leuchtring, der sich am Boden ausbreitet (Zerstörung eines Roboters)
local ringe: { Part } = {} -- acht Ringe reihum, wie die Feuerbälle darunter
local ringNr = 0
function W.ring(pos: Vector3, farbe: Color3?, weite: number?)
	ringNr = ringNr % 8 + 1
	local p = ringe[ringNr]
	if not p or not p.Parent then
		p = Instance.new("Part")
		p.Name = "Ring"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Shape = Enum.PartType.Cylinder
		p.Material = Enum.Material.Neon
		p.Parent = effekte()
		ringe[ringNr] = p
	end
	p.Color = farbe or Color3.fromRGB(61, 252, 255)
	p.Transparency = 0.35
	p.Size = Vector3.new(0.15, 1.5, 1.5)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2)
	local w = weite or 11
	TweenService:Create(p, TweenInfo.new(0.4), { Transparency = 1, Size = Vector3.new(0.15, w, w) }):Play()
end

-- Feuerbälle aus dem Vorrat: im Raketenkrieg und bei Granaten knallt es oft – statt je Explosion eine Kugel zu bauen und
-- wieder wegzuwerfen, werden acht Kugeln reihum benutzt (unsichtbar, solange keine gebraucht wird).
local baelle: { Part } = {}
local ballNr = 0
function W.explosion(pos: Vector3, radius: number)
	ballNr = ballNr % 8 + 1
	local p = baelle[ballNr]
	if not p or not p.Parent then
		p = Instance.new("Part")
		p.Name = "Feuerball"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.Neon
		p.Color = Color3.fromRGB(255, 160, 60)
		p.Parent = effekte()
		baelle[ballNr] = p
	end
	p.Transparency = 0
	p.Size = Vector3.new(1, 1, 1)
	p.Position = pos
	W.blitzlicht(pos, p.Color, math.min(radius * 2.5, 30), 0.35) -- eine der vier Lampen aus dem Vorrat statt eines neuen Lichts je Explosion
	TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Transparency = 1, Size = Vector3.new(radius * 2, radius * 2, radius * 2) }):Play()
	local cam = workspace.CurrentCamera
	local nah = if cam then math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / 120, 0, 1) else 0.5
	W.ton(if radius >= 12 then "rk_einschlag" else "knall", 1, 0.9, pos, if radius >= 12 then 260 else 160) -- kommt hörbar aus seiner Richtung
	W.kick += 0.05 * nah -- Ruck nur bis 120 Studs (hören kann man Explosionen weiter: 160, Raketeneinschläge 260 Studs)
end

-- Trümmer, wenn ein Roboter zerstört wird
local truemmerDa = 0 -- so viele Brocken liegen gerade herum (jeder rechnet 2,5 s lang Physik mit)
local TRUEMMER_MAX = 18
function W.truemmer(pos: Vector3, farbe: Color3?, ohneBrocken: boolean?) -- ohneBrocken: Der Roboter zerfällt schon in seine eigenen Teile (Regung.luau)
	W.funken(pos, Color3.fromRGB(255, 190, 80), 2.2)
	W.ring(pos - Vector3.new(0, 1.8, 0), farbe)
	W.splitter(pos, farbe, 6)
	W.blitzlicht(pos, Color3.fromRGB(255, 200, 120), 22, 0.25)
	if ohneBrocken then return end
	for _ = 1, if Leistung.stufe >= 3 then 7 elseif Leistung.stufe == 2 then 4 else 2 do
		if truemmerDa >= TRUEMMER_MAX then break end -- Mehrfach-Abschüsse: nicht noch mehr Brocken auf einmal
		truemmerDa += 1
		task.delay(2.5, function() truemmerDa -= 1 end)
		local p = Instance.new("Part")
		p.Size = Vector3.new(0.5 + math.random() * 0.5, 0.3 + math.random() * 0.4, 0.5 + math.random() * 0.5)
		p.Material = Enum.Material.Metal
		p.Color = farbe or Color3.fromRGB(120, 128, 145)
		p.CanQuery = false
		p.CanTouch = false
		p.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0.3, 0.2, 1, 1) -- fast ohne Gewicht: schiebt die eigene Figur nicht
		p.CFrame = CFrame.new(pos + Vector3.new(math.random() - 0.5, math.random(), math.random() - 0.5)) * CFrame.Angles(math.random() * 6, math.random() * 6, 0)
		p.AssemblyLinearVelocity = Vector3.new((math.random() - 0.5) * 30, 18 + math.random() * 18, (math.random() - 0.5) * 30)
		p.Parent = effekte()
		Debris:AddItem(p, 2.5)
	end
end

local modellWi: number? = nil -- für diese Waffe ist das Modell in der Hand gebaut
-- Verstecken (Zielfernrohr, Menü, zerstört): Die Waffe wird nicht mehr aus der Welt genommen und später wieder eingehängt
-- (rund 110 Teile, die Roblox jedes Mal neu anmelden musste), sondern einmal weit nach oben geparkt – dort wird sie nicht gezeichnet.
local sichtbar = false
local PARKPLATZ = CFrame.new(0, 20000, 0)
local function verstecken()
	local m = W.modell
	if m and sichtbar then
		sichtbar = false
		if m.PrimaryPart then m:PivotTo(PARKPLATZ) end
	end
end
local function modellWeg()
	sichtbar = false
	if W.modell then
		W.modell:Destroy()
		W.modell = nil
	end
	modellWi = nil
end

-- Neue Waffe vom Server (neues Leben, Gun-Game-Stufe, Zombie-Shop)
function W.setzen(daten: any)
	W.wi = daten.wi
	W.w = daten.w
	W.ammo = daten.ammo
	W.laedt = false
	W.zielt = false
	ladenBis = 0
	W.adsT = 0
	local art0: any = D.WAFFEN[daten.wi]
	W.fern = art0 ~= nil and (art0.m == "sniper" or art0.m == "jagd")
	W.zusatz = if daten.modus == "gg" then "Stufe " .. daten.stufe .. "/" .. daten.stufen else nil
	-- Dieselbe Waffe wie im letzten Leben: Das Modell in der Hand bleibt (rund 110 Teile, die sonst bei jedem Wiedereinstieg
	-- neu gebaut würden – im selben Augenblick wie der eigene Roboter)
	if W.modell and modellWi == daten.wi and W.modell.PrimaryPart then return end
	modellWeg()
	modellWi = daten.wi
	-- Auf „Niedrig“ ohne Kleinteile (Schienenzähne, Rillen, Rotpunkt): rund ein Drittel der Teile, die jedes Bild mitbewegt werden
	local m = Bau.waffe(W.wi, Color3.fromRGB(255, 194, 58), Leistung.stufe <= 1)
	local griff = m.PrimaryPart :: BasePart
	griff.Anchored = true
	griff.Transparency = 1
	-- Hände und Unterarme des Roboters an der Waffe (nur Optik): rechte Hand am Griff, linke unter dem Lauf
	local mu = griff:FindFirstChild("Muendung")
	local vorn = if mu and mu:IsA("Attachment") then mu.Position.Z else -1.4
	local function handteil(name: string, groesse: Vector3, cf: CFrame, farbe: Color3, material: Enum.Material?)
		local t = Instance.new("Part")
		t.Name = name
		t.Size = groesse
		t.Color = farbe
		t.Material = material or Enum.Material.Metal
		t.CanCollide = false
		t.CanQuery = false
		t.CanTouch = false
		t.Massless = true
		t.CastShadow = false
		t.CFrame = griff.CFrame * cf
		t.Parent = m
		local w = Instance.new("WeldConstraint")
		w.Part0 = griff
		w.Part1 = t
		w.Parent = t
	end
	local handFarbe = Color3.fromRGB(58, 66, 82)
	local manschette = Color3.fromRGB(255, 194, 58)
	local function hand(prefix: string, pos: Vector3, rueck: Vector3)
		handteil(prefix .. "Hand", Vector3.new(0.36, 0.42, 0.36), CFrame.new(pos), handFarbe)
		handteil(prefix .. "Finger", Vector3.new(0.38, 0.14, 0.3), CFrame.new(pos + Vector3.new(0, -0.1, -0.2)), Color3.fromRGB(32, 36, 46))
		-- Unterarm läuft nach hinten, außen und unten aus dem Bild
		local ende = pos + rueck
		local mitte = (pos + ende) / 2
		handteil(prefix .. "Arm", Vector3.new(0.3, 0.3, (ende - pos).Magnitude), CFrame.lookAt(mitte, ende), handFarbe)
		handteil(prefix .. "Manschette", Vector3.new(0.34, 0.34, 0.1), CFrame.lookAt(pos + (ende - pos).Unit * 0.3, ende), manschette, Enum.Material.Neon)
	end
	hand("R", Vector3.new(0.02, -0.12, 0.1), Vector3.new(0.5, -0.9, 1.7))
	hand("L", Vector3.new(-0.02, 0.18, vorn * 0.5), Vector3.new(-0.7, -0.9, 1.9))
	W.modell = m
end

function W.name(): string
	local x = D.WAFFEN[W.wi]
	return if x then x.n else ""
end

function W.nachladen()
	if not W.w or W.laedt or W.ammo >= W.w.mag then return end
	W.laedt = true
	W.zielt = false
	ladenBis = os.clock() + W.w.reload
	Aktion:FireServer("laden")
	W.ton("laden", 1, 0.6)
end

local function figur(): (Model?, Humanoid?, BasePart?)
	local c = spieler.Character
	if not c then return nil, nil, nil end
	local h = c:FindFirstChildOfClass("Humanoid")
	local r = c:FindFirstChild("HumanoidRootPart")
	if not h or h.Health <= 0 or not r or not r:IsA("BasePart") then return nil, nil, nil end
	return c, h, r
end
W.figur = figur

-- Wie stark die Schüsse gerade streuen (im Bogenmaß)
function W.streuung(): number
	local w = W.w
	if not w then return 0 end
	local _, h, r = figur()
	local s = if w.sg then w.spread * w.acc else w.inacc
	if r and h then
		local tempo = Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude
		s *= 1 + math.clamp(tempo / 22, 0, 1) * 0.8
		if h.FloorMaterial == Enum.Material.Air then s *= 1.4 end
	end
	if W.zielt then s *= (if w.sg then 0.7 else w.adsI) end
	if W.duckt then s *= (if w.sg then 0.85 else 0.7) end -- geduckt schießt man genauer (Werte des Browser-Spiels)
	return s
end

local function schiessen()
	local w = W.w
	local cam = workspace.CurrentCamera
	local c = figur()
	if not w or not cam or not c then return end
	local jetzt = os.clock()
	local c0: any = c
	local feuer = tonumber(c0:GetAttribute("Feuer")) or 1 -- Adrenalin: 1,3-fach
	if (tonumber(c0:GetAttribute("Tempo")) or 1) <= 0 then return end -- gelähmt
	if W.laedt or jetzt - letzterSchuss < 1 / (w.rate * feuer) then return end
	if W.ammo <= 0 then
		if jetzt - letzterSchuss > 0.4 then
			letzterSchuss = jetzt
			W.ton("leer", 1, 0.5)
			W.nachladen()
		end
		return
	end
	letzterSchuss = jetzt
	W.ammo -= 1
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { c, effekte(), cam }
	local von = cam.CFrame.Position
	local streu = W.streuung()
	local treffer = {}
	local muendung = von + cam.CFrame.LookVector * 2
	if W.modell and sichtbar and W.modell.PrimaryPart then
		local a = W.modell.PrimaryPart:FindFirstChild("Muendung")
		if a and a:IsA("Attachment") then muendung = a.WorldPosition end
	end
	for i = 1, w.count do
		local wx, wy = 0, 0
		if w.sg then
			-- Schrot: eine Kugel in die Mitte, der Rest als Ring
			if i > 1 then
				local ang = (i - 2) / math.max(1, w.count - 1) * math.pi * 2 + math.random() * 0.4
				local rad = streu * (0.55 + math.random() * 0.45)
				wx, wy = math.cos(ang) * rad, math.sin(ang) * rad
			end
		elseif (w.faecher or 0) > 0 and w.count > 1 then
			-- Klassik mit mehreren Kugeln: gleichmäßiger Fächer nebeneinander
			wx = ((i - 1) / (w.count - 1) - 0.5) * w.faecher
		else
			local ang, rad = math.random() * math.pi * 2, streu * math.sqrt(math.random())
			wx, wy = math.cos(ang) * rad, math.sin(ang) * rad
		end
		local richtung = (cam.CFrame * CFrame.Angles(wy, wx, 0)).LookVector
		local hit = workspace:Raycast(von, richtung * w.reichweite, p)
		local ende = if hit then hit.Position else von + richtung * w.reichweite
		-- Raketenkrieg: Die Raketen malt jeder Rechner selbst – der Server bekommt ihre Nummer statt des Teils
		local rak = if hit then hit.Instance:GetAttribute("Rakete") else nil
		table.insert(treffer, { teil = if hit and not rak then hit.Instance else nil, pos = ende, rak = rak })
		W.spur(muendung, ende)
		if hit then
			W.funken(ende, nil, if w.ex > 0 then 1 else 0.4)
			W.splitter(ende, nil, 2)
		end
	end
	Schuss:FireServer(treffer)
	W.schussTon(W.wi, if w.sil then 0.2 else 0.55)
	W.rueckstoss = math.min(1, W.rueckstoss + 0.35 * w.rec)
	W.kick += 0.012 * w.rec * (if W.zielt then 0.6 else 1) * (if W.duckt then 0.8 else 1)
	-- Schwere Waffen (Rückstoß über 1,4) rütteln zusätzlich am Bild – wie im Browser-Spiel
	if w.rec > 1.4 then W.ruetteln = math.min(18, W.ruetteln + w.rec * 1.6) end
	if W.modell and sichtbar then
		W.funken(muendung, Color3.fromRGB(255, 230, 150), 0.35)
		W.blitzlicht(muendung)
	end
	if W.ammo <= 0 then task.delay(0.25, W.nachladen) end
end

-- Jedes Bild: Nachladen abschließen, Dauerfeuer, Waffe vor die Kamera setzen
function W.bild(dt: number, aktiv: boolean, zeigen: boolean)
	local cam = workspace.CurrentCamera
	local w = W.w
	if not cam or not w then return end
	local c, _, r = figur()
	if W.laedt and os.clock() >= ladenBis then
		W.laedt = false
		W.ammo = w.mag
		W.ton("geladen", 1, 0.4)
	end
	if not c or not aktiv then
		verstecken()
		W.feuert = false
		W.adsT = 0
		return
	end
	if W.feuert then schiessen() end
	W.rueckstoss = math.max(0, W.rueckstoss - dt * 5)
	local zielWert = if W.zielt and not W.laedt then 1 else 0
	W.adsT += (zielWert - W.adsT) * math.min(1, dt * (if W.fern then 7 else 11))
	if math.abs(zielWert - W.adsT) < 0.004 then W.adsT = zielWert end
	local m = W.modell
	if m and not zeigen then
		verstecken()
	elseif m and m.PrimaryPart then
		if m.Parent ~= cam then m.Parent = cam end
		sichtbar = true
		local tempo = if r then Vector3.new(r.AssemblyLinearVelocity.X, 0, r.AssemblyLinearVelocity.Z).Magnitude else 0
		wackeln += dt * (4 + tempo * 0.5)
		-- Zielen (adsT wird weiter oben jedes Bild nachgeführt): die Waffe rückt so vor die Kamera, dass das Visier (Anhang „Ziel“) genau in der Bildmitte liegt
		local t = W.adsT
		local schwing = math.clamp(tempo / 17, 0, 1) * (1 - 0.85 * t)
		local huefte = CFrame.new(0.85, -0.95, -1.75)
		local runter = if W.laedt then CFrame.Angles(-0.7, 0, 0.3) * CFrame.new(0, -0.5, 0) else CFrame.new()
		local pose = huefte
		if t > 0 then
			local za = m.PrimaryPart:FindFirstChild("Ziel")
			local zp = if za and za:IsA("Attachment") then za.Position else Vector3.new(0, 0.45, 0)
			local abstand = if W.fern then 1.0 else 1.25
			pose = huefte:Lerp(CFrame.new(0, 0, -abstand) * CFrame.new(-zp), t)
		end
		local rs = W.rueckstoss * (1 - 0.45 * t)
		m:PivotTo(cam.CFrame * pose * CFrame.new(math.sin(wackeln) * 0.04 * schwing, math.abs(math.cos(wackeln)) * 0.04 * schwing, rs * 0.28) * CFrame.Angles(rs * 0.14, 0, 0) * runter)
	end
end

-- ---------- Raketenkrieg: Raketen, Brandfeld ----------
W.raketen = {} :: { [number]: any }
local RAKFARBE = { "#d8dde6", "#6f7d4a", "#c9ced6", "#57d0ff", "#3a3f4a", "#2a2d33", "#b46bff", "#ff7a2e", "#ffd23a" }

local function raketenOrdner(): Instance
	local o = workspace:FindFirstChild("Raketen")
	if not o then
		o = Instance.new("Folder")
		o.Name = "Raketen"
		o.Parent = workspace
	end
	return o :: Instance
end

function W.rakete(e: any)
	local Rk = RD.RAKETEN[e.art]
	if not Rk or typeof(e.p0) ~= "Vector3" or typeof(e.p1) ~= "Vector3" then return end
	local gross = if Rk.id == "titan" then 2.2 elseif Rk.id == "hammer" or Rk.id == "inferno" then 1.5 elseif Rk.id == "schwarm" then 0.7 else 1
	local p = Instance.new("Part")
	p.Name = "Rakete"
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Metal
	p.Color = Bau.farbe(RAKFARBE[e.art] or RAKFARBE[1])
	p.Size = Vector3.new(1.2 * gross, 1.2 * gross, 5 * gross)
	p.Position = e.p0
	p:SetAttribute("Rakete", e.id)
	local glut = Instance.new("PointLight")
	glut.Color = Color3.fromRGB(255, 170, 80)
	glut.Range = math.min(18 * gross, 14)
	glut.Brightness = 3
	glut.Shadows = false
	-- Ein mitfliegendes Licht lässt die Grafik seine ganze Bahn entlang neu rechnen: nur auf „Hoch“, und nie für die sechs Raketen eines Schwarms
	local hell = Leistung.stufe >= 3 and Rk.id ~= "schwarm"
	glut.Enabled = hell
	glut.Parent = p
	local f = Instance.new("Fire")
	f.Heat = 0
	f.Size = 4 * gross
	f.Parent = p
	p.Parent = raketenOrdner()
	W.raketen[e.id] = { teil = p, p0 = e.p0, p1 = e.p1, T = tonumber(e.T) or 6, start = os.clock() - (tonumber(e.t) or 0), flach = tonumber(e.flach), tarn = e.tarn == true, nach = e.nach, licht = glut, hell = hell, feuer = f }
	W.ton("schuss_rpg", 1, 0.5)
end

function W.raketeWeg(id: any)
	local r = W.raketen[id]
	if r then
		r.teil:Destroy()
		W.raketen[id] = nil
	end
end

function W.raketenWeg()
	for id in W.raketen do W.raketeWeg(id) end
end

-- Jedes Bild: Raketen entlang ihrer Bahn bewegen. meinTeam: Tarnkappen auf die eigene Basis sieht man erst im letzten Fünftel
function W.raketenBild(meinTeam: number?)
	local jetzt = os.clock()
	for id, r in W.raketen do
		local t = jetzt - r.start
		if t > r.T + 1.5 then
			W.raketeWeg(id)
		elseif t >= 0 then
			local pos, q = R.rkOrt(r.p0, r.p1, r.T, t, r.flach)
			local vor = R.rkOrt(r.p0, r.p1, r.T, t + 0.05, r.flach)
			r.teil.CFrame = if (vor - pos).Magnitude > 0.001 then CFrame.lookAt(pos, vor, if math.abs((vor - pos).Unit.Y) > 0.999 then Vector3.xAxis else Vector3.yAxis) else CFrame.new(pos)
			local versteckt = r.tarn and r.nach == meinTeam and q < RD.TARN_AB[1]
			r.teil.Transparency = if versteckt then 1 else 0
			r.licht.Enabled = r.hell and not versteckt
			r.feuer.Enabled = not versteckt
		end
	end
end

function W.brandfeld(pos: Vector3, radius: number, sek: number)
	local p = Instance.new("Part")
	p.Name = "Brandfeld"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.Neon
	p.Color = Color3.fromRGB(255, 110, 40)
	p.Transparency = 0.65
	p.Size = Vector3.new(0.3, radius * 2, radius * 2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	p.Parent = effekte()
	Debris:AddItem(p, sek)
end

function W.aus()
	W.adsT = 0
	modellWeg()
	W.w = nil
	W.feuert = false
	W.zielt = false
end

return W
