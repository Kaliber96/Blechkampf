--!strict
-- Waffe in der Ich-Sicht: Modell vor der Kamera, Schießen, Zielen, Nachladen, Leuchtspuren, Mündungsfeuer, Töne.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local D: any = require(RS.Shared.Daten)
local Bau = require(RS.Shared.Bau)
local Lack = require(RS.Shared.Lack)
local R = require(RS.Shared.Regeln)
local RD: any = require(RS.Shared.RaketenDaten)
local Netz = require(RS.Shared.Netz)
local Sprache = require(RS.Shared.Sprache)
local Leistung = require(script.Parent.Leistung)
local Ton = require(script.Parent.Ton)
local WB = require(RS.Shared.WaffenBau)
local Effekte = require(script.Parent.Effekte)
local Haltung = require(script.Parent.Haltung)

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
W.sprintet = false -- Sprinttaste gehalten (setzt Main); die Waffe senkt sich, solange man dabei wirklich läuft und nicht schießt
W.rutscht = false
W.sichtPlus = 0 -- so viel Grad geht das Sichtfeld beim Sprinten und Rutschen auf
W.zusatz = nil :: string?
W.getroffen = nil :: Instance? -- Figur, die der letzte eigene Schuss auf diesem Rechner traf; sie leuchtet auf, sobald der Server den Treffer meldet
local ladenBis = 0
local letzterSchuss = 0
local geklickt = false -- für diesen Druck auf den Abzug hat es schon leer geklickt
local ads = Haltung.feder(20.5, 1) -- Zielen: beginnt weich, endet weich, ohne Überschwingen
local kickBild = 0 -- so viel vom Ruck der Kamera ist gerade zu sehen (zieht in zwei, drei Bildern nach statt zu springen)

-- Töne: Tabelle, Stimmen, Musik und Schritte stehen in Ton.luau; hier nur die gewohnten Namen dafür
W.TON_NAMEN = Ton.TON_NAMEN
W.tonEcht = Ton.eigener
W.tonZahl = Ton.zahl
W.TON_WEIT = Ton.TON_WEIT
W.EINSCHLAG_WEIT = Ton.EINSCHLAG_WEIT
W.SCHILD_WEIT = Ton.SCHILD_WEIT
W.ton = Ton.ton
-- Waffenmodell → Schussgeräusch (wie im Browser-Spiel: AK klingt wie „rifle“, Jagdgewehr wie „sniper“)
local SCHUSS: { [string]: string } = { blaster = "blaster", pistol = "pistol", smg = "smg", shotgun = "shotgun", ak = "rifle", m4 = "m4", deagle = "deagle", sniper = "sniper", lmg = "lmg", rpg = "rpg", jagd = "sniper" }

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

-- Die Effekte selbst (mit ihren Vorräten) stehen in Effekte.luau
W.spur = Effekte.spur
W.funken = Effekte.funken
W.blitzlicht = Effekte.blitzlicht
W.splitter = Effekte.splitter
W.ring = Effekte.ring
W.truemmer = Effekte.truemmer
W.aufblitzen = Effekte.aufblitzen

function W.explosion(pos: Vector3, radius: number)
	Effekte.explosion(pos, radius)
	local cam = workspace.CurrentCamera
	local nah = if cam then math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / 120, 0, 1) else 0.5
	W.ton(if radius >= 12 then "rk_einschlag" else "knall", 1, 0.9, pos, if radius >= 12 then 260 else 160) -- kommt hörbar aus seiner Richtung
	if W.figur() then W.kick = math.max(W.kick, math.min(0.15, W.kick + 0.05 * nah)) end -- nur mit eigener Figur (beim Zuschauen staute er sich auf) und nie mehr als ein kräftiger Stoß; Ruck nur bis 120 Studs (hören kann man Explosionen weiter: 160, Raketeneinschläge 260 Studs)
end

-- Schuss eines anderen: Leuchtspuren, Mündungsfeuer und Einschläge – nur in der Nähe (55 Studs), ferne sieht man ohnehin nicht
local fernStrahl = RaycastParams.new()
fernStrahl.FilterType = Enum.RaycastFilterType.Include
local fernEinschlagAb = 0
-- Knapp vorbei: Kommt eine fremde Kugel dem eigenen Kopf auf 6 Studs nahe, zischt es genau dort. Kugeln, die treffen oder kurz hinter der
-- Mündung vorbeigehen, zischen nicht. Höchstens gut acht Mal je Sekunde.
W.VORBEI = 6
local vorbeiAb = 0
function W.vorbei(von: Vector3, nach: Vector3, auge: Vector3): Vector3?
	local weg = nach - von
	local l = weg.Magnitude
	if l < 8 then return nil end
	local r = weg / l
	local t = (auge - von):Dot(r)
	if t < 8 or t > l - 2 then return nil end -- hinter dem Schützen, zu nah an ihm oder vorher eingeschlagen
	local p = von + r * t
	return if (auge - p).Magnitude <= W.VORBEI then p else nil
end
function W.fremderSchuss(von: Vector3, nach: { Vector3 }, wi: number?, leise: boolean?)
	local w = D.WAFFEN[wi or 1]
	local art = if w then w.m else "blaster"
	local cam = workspace.CurrentCamera
	local auge = if cam then cam.CFrame.Position else von
	for _, ende in nach do
		if art == "rpg" then Effekte.geschoss(von, ende) else Effekte.spur(von, ende, Color3.fromRGB(255, 150, 110)) end
	end
	local erstes = nach[1]
	if not erstes then return end
	if not leise and (auge - von).Magnitude < 65 then Effekte.muendungFern(von, erstes) end
	local jetzt = os.clock()
	if jetzt >= vorbeiAb and art ~= "rpg" then
		local p = W.vorbei(von, erstes, auge)
		if p then
			vorbeiAb = jetzt + 0.12
			W.ton("vorbei", 0.92 + math.random() * 0.2, 0.5, p, 30)
		end
	end
	local karte = workspace:FindFirstChild("Karte")
	if karte and jetzt >= fernEinschlagAb and (auge - erstes).Magnitude < 55 and (erstes - von).Magnitude > 1 then
		fernEinschlagAb = jetzt + 0.06 -- höchstens gut 16 je Sekunde, egal wie viele schießen
		-- Der Server meldet nur den Endpunkt: ein kurzer Strahl davor findet Fläche und Material
		local richtung = (erstes - von).Unit
		fernStrahl.FilterDescendantsInstances = { karte }
		local hit = workspace:Raycast(erstes - richtung * 0.6, richtung * 1.2, fernStrahl)
		if hit then Effekte.einschlag(hit.Position, hit.Normal, hit.Material, hit.Instance.Color, not hit.Instance.Anchored, richtung) end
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
local alt: { modell: Model, bis: number }? = nil -- die vorige Waffe, während sie nach unten verschwindet
local SENKEN = 0.14 -- so lange (Sekunden)
local armC: Model? = nil -- von dieser Figur stammt die Farbe der Arme
local goldTeile: { BasePart } = {} -- Leuchtteile in der Akzentfarbe
local mundung: Attachment? = nil
local auswurf: Attachment? = nil
local waffenArt = "blaster"
local lackTeile: { Lack.Teil } = {} -- Teile der Waffe in der Hand mit ihrer Farbe ohne Lack
W.lack = 0 -- Stufe des Lacks auf der Waffe in der Hand (Meisterschaft)
local function altWeg()
	if alt then
		alt.modell:Destroy()
		alt = nil
	end
end
local function modellWeg()
	sichtbar = false
	altWeg()
	Effekte.muendungSetzen(nil)
	mundung, auswurf = nil, nil
	if W.modell then
		W.modell:Destroy()
		W.modell = nil
	end
	modellWi = nil
end
local GOLD = Color3.fromRGB(255, 194, 58)
-- Waffe und Arme stehen dicht vor der Kamera im vollen Licht: In echtem Studio überstrahlten helle Farben und glühten wie Neon.
-- Darum bekommen sie nur einen Teil ihrer Helligkeit (Leuchtteile bleiben, wie sie sind).
local DAEMPF = 0.62
function W.gedaempft(f: Color3): Color3 return Color3.new(f.R * DAEMPF, f.G * DAEMPF, f.B * DAEMPF) end
local HAUT, GELENK = Color3.fromRGB(70, 130, 180), Color3.fromRGB(50, 56, 70)
-- Arme und Leuchtstreifen in den Farben des eigenen Roboters (Rumpf = Skinfarbe, Brustlicht = Leuchtfarbe)
local function faerben(c: Model)
	local m = W.modell
	if not m then return end
	armC = c
	local rumpf, licht = c:FindFirstChild("Rumpf"), c:FindFirstChild("Brustlicht")
	local haut = if rumpf and rumpf:IsA("BasePart") then rumpf.Color else HAUT
	for _, t in m:GetChildren() do
		if t:IsA("BasePart") and t:GetAttribute("Haut") then
			t.Color = W.gedaempft(if t:GetAttribute("Haut") == 2 then haut:Lerp(Color3.new(1, 1, 1), 0.25) else haut)
		end
	end
	if licht and licht:IsA("BasePart") then
		for _, t in goldTeile do t.Color = licht.Color end
	end
end

-- Waffe in der Hand umfärben (Meisterschaft: gleich nach dem Abschuss, der die Stufe voll macht, oder mit der neuen Waffe)
function W.lackieren(stufe: any)
	W.lack = tonumber(stufe) or 0
	Lack.faerben(lackTeile, W.lack, W.gedaempft)
end

-- Neue Waffe vom Server (neues Leben, Gun-Game-Stufe, Zombie-Shop)
function W.setzen(daten: any)
	W.wi = daten.wi
	W.w = daten.w
	W.ammo = daten.ammo
	W.laedt = false
	W.zielt = false
	ladenBis = 0
	W.adsT, ads.p, ads.v = 0, Vector3.zero, Vector3.zero
	Haltung.ladenEnde()
	Haltung.ziehen()
	local art0: any = D.WAFFEN[daten.wi]
	W.fern = art0 ~= nil and (art0.m == "sniper" or art0.m == "jagd")
	W.zusatz = if daten.modus == "gg" then "Stufe " .. daten.stufe .. "/" .. daten.stufen else nil
	-- Dieselbe Waffe wie im letzten Leben: Das Modell in der Hand bleibt (rund 110 Teile, die sonst bei jedem Wiedereinstieg
	-- neu gebaut würden – im selben Augenblick wie der eigene Roboter)
	if W.modell and modellWi == daten.wi and W.modell.PrimaryPart then
		if (tonumber(daten.lack) or 0) ~= W.lack then W.lackieren(daten.lack) end
		return
	end
	-- Waffenwechsel mitten im Leben: Die alte Waffe sinkt noch kurz nach unten, dann kommt die neue hoch
	local vorige = if sichtbar then W.modell else nil
	if vorige then
		W.modell = nil
		modellWeg()
		alt = { modell = vorige, bis = os.clock() + SENKEN }
	else
		modellWeg()
	end
	modellWi = daten.wi
	-- Auf „Niedrig“ ohne Kleinteile (Schienenzähne, Rillen, Schrauben): nur ein Sechstel der Teile, die jedes Bild mitbewegt werden
	local einfach = Leistung.stufe <= 1
	local m = Bau.waffe(W.wi, GOLD, einfach)
	lackTeile = Lack.teile(m) -- vor den Armen: die bekommen keinen Lack
	local griff = m.PrimaryPart :: BasePart
	griff.Anchored = true
	waffenArt = if art0 then art0.m else "blaster"
	local za = griff:FindFirstChild("Ziel")
	if einfach and za and za:IsA("Attachment") and za:GetAttribute("Art") == 1 then WB.visier(m, griff, za.Position) end -- ohne Punkt könnte man nicht zielen
	WB.arme(waffenArt, m, griff, HAUT, GELENK, GOLD, einfach)
	table.clear(goldTeile)
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") then
			if t.Material ~= Enum.Material.Neon then t.Color = W.gedaempft(t.Color) elseif t.Color == GOLD then table.insert(goldTeile, t) end
		end
	end
	local mu, au = griff:FindFirstChild("Muendung"), griff:FindFirstChild("Auswurf")
	mundung = if mu and mu:IsA("Attachment") then mu else nil
	auswurf = if au and au:IsA("Attachment") then au else nil
	if mundung then Effekte.muendungSetzen(Effekte.muendungBauen(m, griff, mundung)) end
	Haltung.neu(m, waffenArt)
	W.modell = m
	W.lackieren(daten.lack)
	armC = nil
	local c = spieler.Character
	if c then faerben(c) end
end

-- Hülse aus der rechten Seite der Waffe werfen (Blaster und Raketenwerfer haben keine)
Haltung.auswerfen = function()
	local a = auswurf
	local m = W.modell
	local griff = m and m.PrimaryPart
	if not a or not griff or not sichtbar or waffenArt == "blaster" or waffenArt == "rpg" then return end
	local lage = griff.CFrame * CFrame.new(a.Position)
	local v = lage.RightVector * (7 + math.random() * 4) + lage.UpVector * (7 + math.random() * 4) - lage.LookVector * (math.random() * 3)
	local _, _, r = W.figur()
	if r then v += r.AssemblyLinearVelocity end
	Effekte.huelse(lage * CFrame.Angles(0, math.pi / 2, 0), v, waffenArt)
end

-- Klicks der Waffe (Magazin, Verschluss, Pumpe) und die eigenen Schritte kommen im Takt der Bewegung
Haltung.klang = function(name: string, tempo: number, laut: number) W.ton(name, tempo, laut) end
Haltung.tritt = Ton.tritt
-- Leere Hülsen klimpern leise, wenn sie auf harten Boden fallen
Effekte.klimpern = function() W.ton("patrone", 1.35 + math.random() * 0.35, 0.09) end

function W.name(): string
	local x = D.WAFFEN[W.wi]
	return if x then x.n else ""
end

function W.nachladen()
	if not W.w or W.laedt or W.ammo >= W.w.mag or not W.figur() then return end
	W.laedt = true
	W.zielt = false
	ladenBis = os.clock() + W.w.reload
	Haltung.laden(W.w.reload, W.w.mag - W.ammo, W.ammo <= 0)
	Aktion:FireServer("laden")
end

-- Abzug bei leerem Magazin: Es klickt, einmal je Druck
local function leerKlick()
	if geklickt then return end
	geklickt = true
	W.ton("leer", 0.96 + math.random() * 0.08, 0.5)
	Haltung.klick()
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

-- blick: Kamera ohne Rückstoß und Rütteln – die Kugel fliegt dorthin, wo das Fadenkreuz ohne das Wackeln steht
local function schiessen(blick: CFrame)
	local w = W.w
	local cam = workspace.CurrentCamera
	local c = figur()
	if not w or not cam or not c then return end
	local jetzt = os.clock()
	local c0: any = c
	local feuer = tonumber(c0:GetAttribute("Feuer")) or 1 -- Adrenalin: 1,3-fach
	if (tonumber(c0:GetAttribute("Tempo")) or 1) <= 0 then return end -- gelähmt
	if jetzt - letzterSchuss < 1 / (w.rate * feuer) then return end
	if W.ammo <= 0 then
		leerKlick()
		if not W.laedt and jetzt - letzterSchuss > 0.4 then W.nachladen() end
		return
	end
	if W.laedt then return end
	letzterSchuss = jetzt
	geklickt = false
	W.ammo -= 1
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = { c, effekte(), cam }
	local von = blick.Position
	local streu = W.streuung()
	local treffer = {}
	W.getroffen = nil
	local muendung = von + blick.LookVector * 2
	if mundung and sichtbar then muendung = mundung.WorldPosition end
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
		local richtung = (blick * CFrame.Angles(wy, wx, 0)).LookVector
		local hit = workspace:Raycast(von, richtung * w.reichweite, p)
		local ende = if hit then hit.Position else von + richtung * w.reichweite
		-- Raketenkrieg: Die Raketen malt jeder Rechner selbst – der Server bekommt ihre Nummer statt des Teils
		local rak = if hit then hit.Instance:GetAttribute("Rakete") else nil
		table.insert(treffer, { teil = if hit and not rak then hit.Instance else nil, pos = ende, rak = rak })
		if waffenArt == "rpg" then Effekte.geschoss(muendung, ende) else Effekte.spur(muendung, ende) end
		if hit then
			local ziel = hit.Instance
			local figurZ = ziel:FindFirstAncestorOfClass("Model")
			if figurZ and figurZ:FindFirstChildOfClass("Humanoid") then
				Effekte.treffer(ende, hit.Normal, ziel.Name == "Head")
				W.getroffen = figurZ
			elseif w.ex <= 0 then
				Effekte.einschlag(ende, hit.Normal, hit.Material, ziel.Color, rak ~= nil or not ziel.Anchored, richtung)
			end
		end
	end
	Schuss:FireServer(treffer)
	W.schussTon(W.wi, if w.sil then 0.2 else 0.55)
	W.rueckstoss = math.min(1, W.rueckstoss + 0.35 * w.rec)
	W.kick += 0.012 * w.rec * (if W.zielt then 0.6 else 1) * (if W.duckt then 0.8 else 1)
	-- Schwere Waffen (Rückstoß über 1,4) rütteln zusätzlich am Bild – wie im Browser-Spiel
	if w.rec > 1.4 then W.ruetteln = math.min(18, W.ruetteln + w.rec * 1.6) end
	Haltung.schuss(1 / (w.rate * feuer), if W.duckt then 0.85 else 1)
	if W.modell and sichtbar then
		Effekte.muendung(w.rec, w.sil, W.adsT > 0.6)
		if not w.sil then Effekte.blitzlicht(muendung) end
	end
	if W.ammo <= 0 then task.delay(0.25, W.nachladen) end
end

local luftSeit = 0 -- seit wann in der Luft (0 = am Boden)
local luftFall = 0 -- schnellster Fall in diesem Sprung
-- Zusätzliche Bewegung der Kamera, bewusst klein: Ruck beim Schuss, Rütteln schwerer Waffen, Wackeln nach Explosionen und dem eigenen
-- Abschuss, Nicken bei der Landung. Nichts davon springt von Bild zu Bild, und alles klingt bei jeder Bildrate gleich schnell ab.
function W.kameraZusatz(dt: number): CFrame
	local ab = math.exp(-9.5 * dt)
	kickBild += (W.kick - kickBild) * (1 - math.exp(-55 * dt))
	W.kick = if W.kick > 0.0005 then W.kick * ab else 0
	local r = W.ruetteln * 0.0011
	W.ruetteln = if W.ruetteln > 0.05 then W.ruetteln * ab else 0
	local b = Effekte.beben
	local s = b * b * 0.045 + b * 0.006
	local n = Haltung.nicken() + kickBild
	if s < 0.00002 and r <= 0 and math.abs(n) < 0.0002 then return CFrame.new() end
	local z = os.clock()
	return CFrame.Angles(n + math.sin(z * 47) * s + math.noise(z * 17, 0.5) * r, math.sin(z * 39 + 1.3) * s + math.noise(z * 17, 9.5) * r, math.sin(z * 31 + 2.1) * s * 0.8 + math.noise(z * 17, 21.5) * r * 0.6)
end
-- Rückmeldung beim eigenen Abschuss: kurzes, kleines Rütteln
function W.abschussRuck(kopf: boolean) Effekte.beben = math.min(1, Effekte.beben + (if kopf then 0.34 else 0.26)) end

-- Jedes Bild: Nachladen abschließen, Dauerfeuer, Waffe vor die Kamera setzen.
-- blick: Kamera ohne Rückstoß (dorthin fliegen die Kugeln); die Waffe hängt an der Kamera, wie sie wirklich steht – so bleibt das Visier in der Bildmitte
function W.bild(dt: number, aktiv: boolean, zeigen: boolean, blick: CFrame?)
	Effekte.bild(dt)
	local cam = workspace.CurrentCamera
	local w = W.w
	if not cam or not w then
		if W.sichtPlus ~= 0 then W.sichtPlus = 0 end
		Effekte.rutschen(nil)
		return
	end
	local c, h, r = figur()
	if W.laedt and not c then
		W.laedt = false -- zerstört: kein Nachladen auf dem Todesbild
		Haltung.ladenEnde()
	elseif W.laedt and os.clock() >= ladenBis then
		W.laedt = false
		W.ammo = w.mag
		Haltung.ladenEnde()
		W.ton("geladen", 1, 0.3)
	end
	if not c or not aktiv then
		verstecken()
		altWeg()
		Haltung.ruhe()
		Effekte.rutschen(nil)
		W.sichtPlus = 0
		W.feuert = false
		W.adsT, ads.p, ads.v = 0, Vector3.zero, Vector3.zero
		luftSeit = 0
		return
	end
	if W.feuert then schiessen(blick or cam.CFrame) else geklickt = false end
	W.rueckstoss = math.max(0, W.rueckstoss - dt * 5)
	local zielWert = if W.zielt and not W.laedt then 1 else 0
	ads.w = if W.fern then 13 else 20.5
	Haltung.schritt(ads, Vector3.new(zielWert, 0, 0), dt)
	if math.abs(zielWert - ads.p.X) < 0.004 then ads.p, ads.v = Vector3.new(zielWert, 0, 0), Vector3.zero end
	W.adsT = math.clamp(ads.p.X, 0, 1)
	-- Bewegung der Figur: Tempo, Sprung und Landung
	local v = if r then r.AssemblyLinearVelocity else Vector3.zero
	local tempo = Vector3.new(v.X, 0, v.Z).Magnitude
	local jetzt = os.clock()
	if h and r then
		if h.FloorMaterial == Enum.Material.Air then
			if luftSeit == 0 then luftSeit, luftFall = jetzt, 0 end
			luftFall = math.min(luftFall, v.Y)
		elseif luftSeit > 0 then
			if jetzt - luftSeit > 0.25 then
				local stark = math.clamp(math.max((jetzt - luftSeit) * 0.7, -luftFall / 55), 0.3, 1.3)
				Haltung.landen(stark)
				Effekte.landung(r.Position - Vector3.new(0, 2.1, 0), stark, h.FloorMaterial)
			end
			luftSeit = 0
		end
		Effekte.rutschen(if W.rutscht and luftSeit == 0 then r.Position - Vector3.new(0, 2.1, 0) else nil, h.FloorMaterial)
	end
	-- Takt der Schritte: Er läuft auch weiter, wenn die Waffe gerade nicht zu sehen ist (Fernrohr)
	local luft = luftSeit > 0
	Ton.takt()
	Haltung.takt(dt, tempo, not luft and not W.rutscht)
	-- Lauf-Haltung erst kurz nach dem letzten Schuss: Wer beim Rennen einzeln schießt, dessen Waffe bleibt oben
	local rennt = W.sprintet and tempo > 14 and not W.feuert and not W.zielt and not W.duckt and jetzt - letzterSchuss > 0.3
	local plus = if W.rutscht then 9 elseif rennt then 5 else 0
	W.sichtPlus += (plus - W.sichtPlus) * (1 - math.exp(-8 * dt))
	if math.abs(W.sichtPlus - plus) < 0.02 then W.sichtPlus = plus end
	local a = alt
	if a then
		-- die vorige Waffe sinkt weg
		local f = 1 - (a.bis - jetzt) / SENKEN
		if f >= 1 or not zeigen or not a.modell.PrimaryPart then
			altWeg()
			Haltung.ziehen()
		else
			a.modell:PivotTo(cam.CFrame * Haltung.weg(f))
		end
	end
	local m = W.modell
	if m and (not zeigen or alt) then
		verstecken()
		if not zeigen then Haltung.ruhe() end -- im Fernrohr staut sich nichts auf: das Fadenkreuz stimmt, beim Absetzen schlägt nichts aus
	elseif m and m.PrimaryPart then
		if armC ~= c then faerben(c) end
		if m.Parent ~= cam then m.Parent = cam end
		sichtbar = true
		local lage = Haltung.bild(dt, blick or cam.CFrame, {
			t = W.adsT, tempo = tempo, fall = v.Y, luft = luft,
			seit = if tempo > 1 then v:Dot(cam.CFrame.RightVector) / 17 else 0, vor = if tempo > 1 then v:Dot(cam.CFrame.LookVector) / 17 else 0,
			sprint = rennt, rutscht = W.rutscht, duckt = W.duckt, leer = W.ammo <= 0, fern = W.fern,
		})
		m:PivotTo(cam.CFrame * lage)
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
	Effekte.schweif(p, gross)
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

-- Rückstoß und Rütteln auf null: neues Leben, Matchende
function W.ruhe()
	W.kick, kickBild, W.ruetteln, W.rueckstoss = 0, 0, 0, 0
end

function W.aus()
	W.ruhe()
	W.adsT = 0
	W.sichtPlus = 0
	Effekte.leeren()
	modellWeg()
	W.w = nil
	W.feuert = false
	W.zielt = false
end

return W
