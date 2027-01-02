--!strict
-- Waffe in der Ich-Sicht: Modell vor der Kamera, Schießen, Zielen, Nachladen, Leuchtspuren, Mündungsfeuer, Töne.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local D: any = require(RS.Shared.Daten)
local Bau = require(RS.Shared.Bau)
local Lack = require(RS.Shared.Lack)
local Netz = require(RS.Shared.Netz)
local Sprache = require(RS.Shared.Sprache)
local Leistung = require(script.Parent.Leistung)
local Glas = require(script.Parent.Glas)
local Ton = require(script.Parent.Ton)
local WB = require(RS.Shared.WaffenBau)
local Effekte = require(script.Parent.Effekte)
local Knallton = require(script.Parent.Knallton)
local Haltung = require(script.Parent.Haltung)
local Raketenbild = require(script.Parent.Raketenbild)
local Wurfhand = require(script.Parent.Wurfhand)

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
W.schussFarbe = 0 -- Nummer aus Zier.SCHUESSE, 0 = ohne (setzt Main aus dem eigenen Spielstand)
W.nachSchuss = nil :: ((von: Vector3, nach: Vector3) -> ())? -- Rückruf je Kugel: Spielereibild.luau (Dinge an den Wänden)
W.nachEinschlag = nil :: ((pos: Vector3, normale: Vector3, stoff: any, flug: Vector3?, eigen: boolean) -> ())? -- Rückruf: Effektkampf.luau spielt den Klang des Stoffs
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
		b.AutoLocalize = false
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
	t.TextColor3 = if krit then Glas.AKZENT else Color3.new(1, 1, 1)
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
-- Auch sie kommen aus einem Vorrat: Im Raketenkrieg steht bei jedem Stück Schrott eines da
local WORT_VORRAT = 10
local wortFrei: { { anker: Part, schild: BillboardGui, text: TextLabel } } = {}
function W.wort(pos: Vector3, was: string, farbe: Color3?)
	local w1 = table.remove(wortFrei)
	if not w1 or not w1.anker.Parent then
		local anker = Instance.new("Part")
		anker.Name = "Wort"
		anker.Anchored = true
		anker.CanCollide = false
		anker.CanQuery = false
		anker.CanTouch = false
		anker.Transparency = 1
		anker.Size = Vector3.new(0.2, 0.2, 0.2)
		local b = Instance.new("BillboardGui")
		b.AutoLocalize = false
		b.Size = UDim2.fromOffset(200, 36)
		b.AlwaysOnTop = true
		b.LightInfluence = 0
		b.MaxDistance = 220
		b.Parent = anker
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.Font = Enum.Font.GothamBold
		t.TextSize = 20
		t.Parent = b
		anker.Parent = effekte()
		w1 = { anker = anker, schild = b, text = t }
	end
	local wort: { anker: Part, schild: BillboardGui, text: TextLabel } = w1 :: any
	local anker, t = wort.anker, wort.text
	anker.Position = pos + Vector3.new(0, 2.6, 0)
	t.Text = Sprache.t(was)
	t.TextColor3 = farbe or Color3.new(1, 1, 1)
	t.TextTransparency, t.TextStrokeTransparency = 0, 0.3
	wort.schild.Enabled = true
	TweenService:Create(anker, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = anker.Position + Vector3.new(0, 2, 0) }):Play()
	TweenService:Create(t, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	task.delay(1, function()
		if not anker.Parent then return end
		if #wortFrei < WORT_VORRAT then
			wort.schild.Enabled = false
			table.insert(wortFrei, wort)
		else
			anker:Destroy()
		end
	end)
end

-- Granate des Granatwerfers: fliegt im Bogen zum Ziel (die Explosion meldet der Server danach)
-- Sie fliegt sich überschlagend im Bogen, schlägt kurz vor dem Ende auf, hüpft noch einmal und rollt an ihre Stelle – dort knallt es (das meldet der Server)
local granatenTeil = Effekte.bausteine.reihum(6, function(): Part
	local p = Effekte.bausteine.teil("Wurfgranate", Enum.PartType.Cylinder, Enum.Material.Metal)
	p.Size = Vector3.new(0.72, 0.5, 0.5)
	p.Color = Color3.fromRGB(74, 84, 62)
	p.Transparency = 1
	local t = Instance.new("Trail")
	for i, s in { -1, 1 } do
		local a = Instance.new("Attachment")
		a.Position = Vector3.new(0, 0.14 * s, 0)
		a.Parent = p
		if i == 1 then t.Attachment0 = a else t.Attachment1 = a end
	end
	t.FaceCamera = true
	t.Lifetime = 0.32
	t.Color = ColorSequence.new(Color3.fromRGB(214, 176, 255), Color3.fromRGB(150, 146, 152)) -- ein Hauch Violett: So erkennt man die Granaten aus der Fähigkeit
	t.Transparency = NumberSequence.new(0.45, 1)
	t.LightEmission = 0.4
	t.Enabled = false
	t.Parent = p
	p.Parent = effekte()
	return p
end, Effekte.bausteine.da)
local AUFPRALL = 0.74 -- nach diesem Anteil der Flugzeit ist sie am Boden
function W.granate(von: Vector3, nach: Vector3, sek: number)
	local p = granatenTeil()
	local spur = p:FindFirstChildOfClass("Trail") :: Trail
	local unten = Effekte.bodenUnter(nach + Vector3.new(0, 1, 0), 9) or nach
	local ziel = Vector3.new(nach.X, unten.Y + 0.28, nach.Z)
	local auf = von:Lerp(ziel, 0.9)
	auf = Vector3.new(auf.X, ziel.Y, auf.Z)
	local quer = Vector3.new(nach.X - von.X, 0, nach.Z - von.Z)
	local achse = if quer.Magnitude > 0.1 then Vector3.yAxis:Cross(quer.Unit) else Vector3.xAxis
	p.CFrame = CFrame.new(von)
	p.Transparency = 0
	spur:Clear()
	spur.Enabled = Leistung.stufe >= 2
	local t0, geklackt = os.clock(), 0
	p:SetAttribute("Ab", t0)
	local lauf: RBXScriptConnection
	lauf = game:GetService("RunService").Heartbeat:Connect(function()
		local f = (os.clock() - t0) / sek
		if f >= 1 or not p.Parent or p:GetAttribute("Ab") ~= t0 then -- vorbei, weggeräumt oder schon wieder neu geworfen
			lauf:Disconnect()
			if p:GetAttribute("Ab") == t0 then
				p.Transparency = 1
				spur.Enabled = false
			end
			return
		end
		local ort: Vector3
		if f < AUFPRALL then
			local x = f / AUFPRALL
			ort = von:Lerp(auf, x) + Vector3.new(0, math.sin(x * math.pi) * 7, 0)
		else
			local x = (f - AUFPRALL) / (1 - AUFPRALL)
			ort = auf:Lerp(ziel, 1 - (1 - x) ^ 2) + Vector3.new(0, math.abs(math.sin(math.min(x * 1.5, 1) * math.pi)) * 0.7, 0)
			if geklackt == 0 then
				geklackt = 1
				Ton.ton("fx_blech", 1.05, 0.4, ort, 50)
			elseif geklackt == 1 and x > 0.66 then
				geklackt = 2
				Ton.ton("kn_rollen", 1.1, 0.35, ort, 45)
			end
		end
		p.CFrame = CFrame.new(ort) * CFrame.fromAxisAngle(achse, math.min(f, 0.96) * 17)
	end)
end

-- Die Effekte selbst (mit ihren Vorräten) stehen in Effekte.luau
W.spur = Effekte.spur
W.funken = Effekte.funken
W.blitzlicht = Effekte.blitzlicht
W.lichtFarbe = Effekte.lichtFarbe
W.splitter = Effekte.splitter
W.ring = Effekte.ring
W.truemmer = Effekte.truemmer
W.aufblitzen = Effekte.aufblitzen

-- Ruck der eigenen Kamera bei einer Explosion, bis 120 Studs (hören kann man sie weiter)
local function ruck(pos: Vector3)
	local cam = workspace.CurrentCamera
	local nah = if cam then math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / 120, 0, 1) else 0.5
	if W.figur() then W.kick = math.max(W.kick, math.min(0.15, W.kick + 0.05 * nah)) end -- nur mit eigener Figur (beim Zuschauen staute er sich auf) und nie mehr als ein kräftiger Stoß
end
function W.explosion(pos: Vector3, radius: number)
	local lage = Effekte.explosion(pos, radius)
	Knallton.explosion(pos, radius, lage.innen) -- kommt hörbar aus seiner Richtung
	ruck(pos)
end
Raketenbild.stoss = function(pos: Vector3, _radius: number) ruck(pos) end

-- Welche Schussfarbe bei dieser Waffe gilt; nil = keine. Raketen sehen immer gleich aus. sf kommt aus dem Netz: nur echte Zahlen zählen
-- (ob es die Nummer gibt, prüft Zier.stueck in Effekte.luau)
function W.farbeFuer(wi: number?, sf: any): number?
	local w = D.WAFFEN[wi or 1]
	return if type(sf) == "number" and sf > 0 and not (w and w.m == "rpg") then sf else nil
end
local FARBKUGELN = 3 -- Schrot: Schein, Funken und Schweif nur für die ersten drei Kugeln, die übrigen fliegen einfach in der Farbe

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
-- Der Kern eines Roboters (HumanoidRootPart) ist ein unsichtbarer Würfel um den runden Rumpf. Er stößt an, darum trifft ihn auch der Schuss, obwohl er
-- CanQuery = false hat (das wirkt nur bei Teilen, die nicht anstoßen – in Studio nachgemessen). Seine Oberkante reicht über das untere Drittel des
-- Kopfes: Dort zählte ein Kopfschuss als Körpertreffer. Darum: ohne den Kern noch einmal, und trifft das den Kopf derselben Figur, gilt der.
local kopfStrahl = RaycastParams.new()
kopfStrahl.FilterType = Enum.RaycastFilterType.Exclude
function W.genauer(hit: RaycastResult?, von: Vector3, weg: Vector3, ohne: { Instance }): RaycastResult?
	if not hit or hit.Instance.Name ~= "HumanoidRootPart" then return hit end
	local liste = table.clone(ohne)
	table.insert(liste, hit.Instance)
	kopfStrahl.FilterDescendantsInstances = liste
	local z = workspace:Raycast(von, weg, kopfStrahl)
	-- Bosse: Ihr Kern liegt unsichtbar unten am Boden, bei den Fliegern weit unter dem Leib. Er zählt nie – der Schuss geht hindurch
	local figur = hit.Instance.Parent
	if figur and figur:GetAttribute("Boss") ~= nil then return z end
	return if z and (z.Instance.Name == "Head" or z.Instance.Name == "Visier") and z.Instance.Parent == hit.Instance.Parent then z else hit
end
-- Kein Einschussloch an Bewegtem und an unsichtbaren Körpern (Hüllen der Karte, Klötze der Raketenbasen): Es schwebte sonst vor dem, was man sieht
local function ohneLoch(teil: BasePart): boolean
	return not teil.Anchored or teil.Name == "Huelle" or teil.LocalTransparencyModifier >= 1
end

function W.fremderSchuss(von: Vector3, nach: { Vector3 }, wi: number?, leise: boolean?, sf: any)
	local w = D.WAFFEN[wi or 1]
	local art = if w then w.m else "blaster"
	local cam = workspace.CurrentCamera
	local auge = if cam then cam.CFrame.Position else von
	local nr = W.farbeFuer(wi, sf)
	for i, ende in nach do
		-- Trifft die Kugel einen selbst oder fliegt sie dicht am Auge vorbei, bleibt nur der Kern: Schein, Blitz und Nachglühen füllten sonst das Bild
		local weg = ende - von
		local t = math.clamp((auge - von):Dot(weg) / math.max(0.01, weg:Dot(weg)), 0, 1)
		local dicht = (auge - von - weg * t).Magnitude < 5
		if art == "rpg" then Effekte.geschoss(von, ende) else Effekte.spur(von, ende, Color3.fromRGB(255, 124, 98), nr, i > FARBKUGELN or dicht) end
	end
	local erstes = nach[1]
	if not erstes then return end
	if not leise and (auge - von).Magnitude < 65 then Effekte.muendungFern(von, erstes, nr) end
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
		if hit then
			local ort, stoff = Effekte.scheibe(hit)
			Effekte.einschlag(ort, hit.Normal, stoff, hit.Instance.Color, ohneLoch(hit.Instance), richtung, nr)
			local antwort = W.nachEinschlag
			if antwort then antwort(ort, hit.Normal, stoff, richtung, false) end
		end
	end
end

local modellWi: number? = nil -- für diese Waffe ist das Modell in der Hand gebaut
local modellAtt = "" -- mit diesen Aufsätzen (leer = keine zu sehen)
local blassTeile: { BasePart } = {} -- Rohr des Zielfernrohrs: verblasst beim Zielen, sonst sähe man nichts
local blassWert = 0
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
local GOLD = Glas.AKZENT -- Leuchtteile der eigenen Waffe
-- Waffe und Arme stehen dicht vor der Kamera im vollen Licht: In echtem Studio überstrahlten helle Farben und glühten wie Neon.
-- Darum bekommen sie nur einen Teil ihrer Helligkeit (Leuchtteile bleiben, wie sie sind).
local DAEMPF = 0.62
function W.gedaempft(f: Color3): Color3 return Color3.new(f.R * DAEMPF, f.G * DAEMPF, f.B * DAEMPF) end
local HAUT, GELENK = Color3.fromRGB(70, 130, 180), Color3.fromRGB(50, 56, 70)
-- Arme und Leuchtstreifen in den Farben des eigenen Roboters (Rumpf = Skinfarbe, Brustlicht = Leuchtfarbe)
local function hautFaerben(c: Model, m: Model): Instance?
	local rumpf, licht = c:FindFirstChild("Rumpf"), c:FindFirstChild("Brustlicht")
	local haut = if rumpf and rumpf:IsA("BasePart") then rumpf.Color else HAUT
	for _, t in m:GetChildren() do
		if t:IsA("BasePart") and t:GetAttribute("Haut") then
			t.Color = W.gedaempft(if t:GetAttribute("Haut") == 2 then haut:Lerp(Color3.new(1, 1, 1), 0.25) else haut)
		end
	end
	return licht
end
local function faerben(c: Model)
	local m = W.modell
	if not m then return end
	armC = c
	local licht = hautFaerben(c, m)
	if licht and licht:IsA("BasePart") then
		for _, t in goldTeile do t.Color = licht.Color end
	end
end
-- Der Arm, der Granaten wirft, sieht aus wie die Arme an der Waffe
local wurfC: Model? = nil
local function wurfFaerben(c: Model)
	local m = Wurfhand.modell
	if not m then return end
	wurfC = c
	local licht = hautFaerben(c, m)
	for _, t in m:GetChildren() do
		if licht and licht:IsA("BasePart") and t:IsA("BasePart") and t.Material == Enum.Material.Neon then t.Color = licht.Color end
	end
end
Wurfhand.gebaut = function() wurfC = nil end
Haltung.seitlich = Wurfhand.waffe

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
	-- Gekaufte Aufsätze sieht man nur auf „Hoch“ und nur an der eigenen Waffe
	local att: { number }? = if Leistung.stufe >= 3 and type(daten.att) == "table" then daten.att else nil
	local attNeu = if att then table.concat({ att[1] or 0, att[2] or 0, att[3] or 0, att[4] or 0 }) else ""
	if attNeu == "0000" then att, attNeu = nil, "" end
	if W.modell and modellWi == daten.wi and modellAtt == attNeu and W.modell.PrimaryPart then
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
	modellWi, modellAtt = daten.wi, attNeu
	-- Auf „Niedrig“ ohne Kleinteile (Schienenzähne, Rillen, Schrauben): nur ein Sechstel der Teile, die jedes Bild mitbewegt werden
	local einfach = Leistung.stufe <= 1
	local m = Bau.waffe(W.wi, GOLD, einfach)
	lackTeile = Lack.teile(m) -- vor den Armen: die bekommen keinen Lack
	local griff = m.PrimaryPart :: BasePart
	griff.Anchored = true
	waffenArt = if art0 then art0.m else "blaster"
	local za = griff:FindFirstChild("Ziel")
	local zielArt = if za then za:GetAttribute("Art") else nil
	if einfach and za and za:IsA("Attachment") and (zielArt == 1 or zielArt == 3) then WB.visier(m, griff, za.Position, zielArt == 3) end -- ohne Punkt könnte man nicht zielen
	blassTeile, blassWert = if att then WB.aufsaetze(waffenArt, m, griff, att, GOLD) else {}, 0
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

local schussStrahl = RaycastParams.new()
schussStrahl.FilterType = Enum.RaycastFilterType.Exclude
local schussOhne: { Instance } = {}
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
	local takt = 1 / (w.rate * feuer)
	if jetzt - letzterSchuss < takt then return end
	if W.ammo <= 0 then
		leerKlick()
		if not W.laedt and jetzt - letzterSchuss > 0.4 then W.nachladen() end
		return
	end
	if W.laedt then return end
	-- Der Rest des Bildes zählt zum nächsten Takt (sonst schießen schnelle Waffen langsamer, als in der Tabelle steht: LMG 8,6 statt 9,5 je Sekunde bei 60 Bildern).
	-- Nur bis 0,05 s: Nach einer Pause sammelt sich nichts an, und der Server nimmt jeden Schuss an
	letzterSchuss = if jetzt - letzterSchuss < takt + 0.05 then letzterSchuss + takt else jetzt
	geklickt = false
	if not W.w.endlos then W.ammo -= 1 end -- private Runde mit endloser Munition
	local fx = effekte()
	local ohne = schussOhne
	if ohne[1] ~= c or ohne[2] ~= fx or ohne[3] ~= cam then -- nur neu, wenn sich etwas geändert hat (neues Leben), nicht bei jedem Schuss
		ohne = { c, fx, cam }
		schussOhne = ohne
		schussStrahl.FilterDescendantsInstances = ohne
	end
	local p = schussStrahl
	local von = blick.Position
	local streu = W.streuung()
	local treffer = {}
	W.getroffen = nil
	local farbe = W.farbeFuer(W.wi, W.schussFarbe)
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
		local hit = W.genauer(workspace:Raycast(von, richtung * w.reichweite, p), von, richtung * w.reichweite, ohne)
		local ende = if hit then hit.Position else von + richtung * w.reichweite
		-- Raketenkrieg: Die Raketen malt jeder Rechner selbst – der Server bekommt ihre Nummer statt des Teils
		local rak = if hit then hit.Instance:GetAttribute("Rakete") else nil
		table.insert(treffer, { teil = if hit and not rak then hit.Instance else nil, pos = ende, rak = rak })
		if W.nachSchuss then W.nachSchuss(von, ende) end
		if waffenArt == "rpg" then Effekte.geschoss(muendung, ende) else Effekte.spur(muendung, ende, nil, farbe, i > FARBKUGELN or not sichtbar) end -- im Fernrohr nur der Kern: Schein und Blitz lägen genau auf dem Ziel
		if hit then
			local ziel = hit.Instance
			local figurZ = ziel:FindFirstAncestorOfClass("Model")
			if figurZ and figurZ:FindFirstChildOfClass("Humanoid") then
				Effekte.treffer(ende, hit.Normal, ziel.Name == "Head" or ziel.Name == "Kern", farbe) -- Kern: die Schwachstelle eines Bosses
				W.getroffen = figurZ
			elseif w.ex <= 0 then
				local ort, stoff = Effekte.scheibe(hit)
				Effekte.einschlag(ort, hit.Normal, stoff, ziel.Color, rak ~= nil or ohneLoch(ziel), richtung, farbe)
				local nach = W.nachEinschlag
				if nach then nach(ort, hit.Normal, stoff, richtung, true) end
			end
		end
	end
	Schuss:FireServer(treffer, W.wi)
	W.schussTon(W.wi, if w.sil then 0.2 else 0.55)
	W.rueckstoss = math.min(1, W.rueckstoss + 0.35 * w.rec)
	W.kick += 0.012 * w.rec * (if W.zielt then 0.6 else 1) * (if W.duckt then 0.8 else 1)
	-- Schwere Waffen (Rückstoß über 1,4) rütteln zusätzlich am Bild – wie im Browser-Spiel
	if w.rec > 1.4 then W.ruetteln = math.min(18, W.ruetteln + w.rec * 1.6) end
	Haltung.schuss(1 / (w.rate * feuer), if W.duckt then 0.85 else 1)
	if W.modell and sichtbar then
		Effekte.muendung(w.rec, w.sil, W.adsT > 0.6, farbe)
		if not w.sil then Effekte.blitzlicht(muendung, Effekte.lichtFarbe(farbe)) end
	end
	if W.ammo <= 0 then
		task.delay(0.25, function()
			if W.w == w then W.nachladen() end -- inzwischen eine andere Waffe (Gun Game, Wechsel): Deren volles Magazin wird nicht nachgeladen
		end)
	end
end

-- Steht ein Gegner im Fadenkreuz, aber weiter weg, als die Waffe reicht? Dann wird das Fadenkreuz grau (Gui.kreuzFern). Die Reichweite ist die des
-- Servers samt Aufsätzen (w.reichweite). Höchstens ein Strahl je Zehntelsekunde, keiner beim Zielen (da ist kein Fadenkreuz) und keiner,
-- wenn die Waffe ohnehin so weit reicht wie der Strahl.
W.zuFern = false
W.BLICKWEIT = 250
local fernAb = 0
local blickStrahl = RaycastParams.new()
blickStrahl.FilterType = Enum.RaycastFilterType.Exclude
local function fernPruefen(c: Model, cam: Camera, blick: CFrame, jetzt: number)
	local w = W.w
	if not w then return end
	if jetzt < fernAb then return end
	fernAb = jetzt + 0.1
	W.zuFern = false
	if W.adsT >= 0.3 or w.reichweite >= W.BLICKWEIT then return end
	blickStrahl.FilterDescendantsInstances = { c, effekte(), cam }
	local hit = workspace:Raycast(blick.Position, blick.LookVector * W.BLICKWEIT, blickStrahl)
	if not hit or (hit.Position - blick.Position).Magnitude <= w.reichweite then return end
	local ziel = hit.Instance:FindFirstAncestorOfClass("Model")
	local hum = ziel and ziel:FindFirstChildOfClass("Humanoid")
	if not ziel or not hum or hum.Health <= 0 then return end
	local seite = ziel:GetAttribute("Seite")
	W.zuFern = seite == nil or seite ~= c:GetAttribute("Seite") -- beim eigenen Team bleibt es weiß
end

local luftSeit = 0 -- seit wann in der Luft (0 = am Boden)
local luftFall = 0 -- schnellster Fall in diesem Sprung
-- Landung in der Lobby, wo man sich von außen sieht: Das Bild sackt kurz mit in die Knie (stark = 0 … 1); wer „weniger Bewegung“ einstellt, bekommt das nicht
local sack, sackt = Haltung.feder(15, 0.8), false
function W.landeStoss(stark: number)
	local ruhig = false
	pcall(function() ruhig = game:GetService("GuiService").ReducedMotionEnabled == true end)
	if ruhig then return end
	sack.v += Vector3.new(0, -3 - 9 * stark, 0)
	sackt = true
end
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
	local tiefer = Wurfhand.kamera(dt) or CFrame.new()
	if sackt then
		Haltung.schritt(sack, Vector3.zero, dt)
		if math.abs(sack.p.Y) < 0.002 and math.abs(sack.v.Y) < 0.05 then sackt, sack.p, sack.v = false, Vector3.zero, Vector3.zero end
		tiefer *= CFrame.new(sack.p)
	end
	if s < 0.00002 and r <= 0 and math.abs(n) < 0.0002 then return tiefer end
	local z = os.clock()
	return tiefer * CFrame.Angles(n + math.sin(z * 47) * s + math.noise(z * 17, 0.5) * r, math.sin(z * 39 + 1.3) * s + math.noise(z * 17, 9.5) * r, math.sin(z * 31 + 2.1) * s * 0.8 + math.noise(z * 17, 21.5) * r * 0.6)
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
		W.zuFern = false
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
		Wurfhand.aus()
		Haltung.links = 0
		altWeg()
		Haltung.ruhe()
		Effekte.rutschen(nil)
		W.sichtPlus = 0
		W.zuFern = false
		W.feuert = false
		W.adsT, ads.p, ads.v = 0, Vector3.zero, Vector3.zero
		luftSeit = 0
		return
	end
	-- Granate: Die Hand rechnet zuerst, die Waffe weicht ihr aus. Geschossen wird erst wieder, wenn die Waffe zurück ist
	Wurfhand.takt(dt, cam.CFrame, cam)
	Haltung.links = Wurfhand.weg()
	if Wurfhand.aktiv() then
		if Wurfhand.sperrt() then W.zielt = false end
		if wurfC ~= c then wurfFaerben(c) end
	end
	if W.feuert and not Wurfhand.sperrt() then schiessen(blick or cam.CFrame) else geklickt = false end
	W.rueckstoss = math.max(0, W.rueckstoss - dt * 5)
	local zielWert = if W.zielt and not W.laedt then 1 else 0
	ads.w = if W.fern then 13 else 20.5
	Haltung.schritt(ads, Vector3.new(zielWert, 0, 0), dt)
	if math.abs(zielWert - ads.p.X) < 0.004 then ads.p, ads.v = Vector3.new(zielWert, 0, 0), Vector3.zero end
	W.adsT = math.clamp(ads.p.X, 0, 1)
	fernPruefen(c, cam, blick or cam.CFrame, os.clock())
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
		if blassTeile[1] then
			local f = math.floor(math.clamp(W.adsT / 0.4, 0, 1) * 10 + 0.5) / 10
			if f ~= blassWert then
				blassWert = f
				for _, t in blassTeile do t.LocalTransparencyModifier = f end
			end
		end
	end
end

-- ---------- Raketenkrieg: Raketen, Brandfeld ----------
-- Aussehen, Flug, Einschläge und Töne stehen in Raketenbild.luau; hier nur die gewohnten Namen dafür
W.raketen = Raketenbild.raketen
W.rakete = Raketenbild.start
W.raketeWeg = Raketenbild.weg
W.raketenWeg = Raketenbild.alleWeg
W.raketenBild = Raketenbild.bild
W.raketeEinschlag = Raketenbild.einschlag
W.raketeAbgefangen = Raketenbild.abgefangen
W.brandfeld = Raketenbild.brand
W.flak = Raketenbild.flak
W.kernFaellt = Raketenbild.kernFaellt
W.faelltMit = Raketenbild.faelltMit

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
	Wurfhand.aus()
	W.w = nil
	W.feuert = false
	W.zielt = false
end

return W
