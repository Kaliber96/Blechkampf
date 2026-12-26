--!strict
-- Siegerehrung am Matchende: Die drei Besten (im Team: die Besten des Siegerteams, bei Zombies: die ganze Gruppe) fahren als echte Roboter mit Skin, Hut und Waffe
-- nacheinander auf Hebebühnen aus dem Boden. Der Sieger kommt zuletzt: Licht an, Konfetti, Feuerwerk, eine Krone schwebt herab, die Kamera fährt ganz nah heran.
-- Danach zeigt Ansage.luau die Rangliste.
-- Alles steht nur auf dem eigenen Rechner in einer eigenen kleinen Halle, weit weg von Karte und Lobby, und wird jedes Mal ganz abgeräumt.
-- Den Ablauf führt ein einziger Faden (S.start), die Bewegung macht S.bild (Main.client.luau, jedes Bild). Beine, Arme und Gesten: Regung.luau, Skins: SkinLeben.luau.
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local HutBau = require(RS.Shared.HutBau)
local Lack = require(RS.Shared.Lack)
local SkinBild = require(RS.Shared.SkinBild)
local Sprache = require(RS.Shared.Sprache)
local Text = require(script.Parent.Text)
local Goldschild = require(script.Parent.Goldschild)
local Hud = require(script.Parent.Hud)
local Glas = require(script.Parent.Glas)
local W = require(script.Parent.Werk)
local Vollbild = require(script.Parent.Vollbild)
local Leistung = require(script.Parent.Leistung)
local Regung = require(script.Parent.Regung)
local SkinLeben = require(script.Parent.SkinLeben)

local S = {}
local PI = math.pi
local sin, cos = math.sin, math.cos
local rgb, V, CF, WINKEL = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GOLD, SILBER, BRONZE = rgb(255, 205, 70), rgb(205, 216, 232), rgb(224, 142, 82)
local NEON, GLATT, METALL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal
local WALZE, KUGEL = Enum.PartType.Cylinder, Enum.PartType.Ball
local LIEGT = WINKEL(0, 0, PI / 2) -- Walze mit senkrechter Achse
local ACHSE_Z = WINKEL(0, PI / 2, 0) -- Walze mit Achse nach vorn und hinten
local GLITZER, RAUCH, WELLE = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds", "rbxasset://textures/particles/explosion01_shockwave_main.dds"

S.ORT = V(-4000, 0, 0) -- Mitte der Halle; die Roboter schauen nach −z, dort fährt die Kamera
S.SEK = 6.6 -- so lange dauert alles ab Matchende (die ersten 0,8 s ist noch der alte Platz oder die dunkle Blende zu sehen)
S.DUNKEL, S.AUF = 0.3, 0.8 -- Blende zu, Blende geht auf: dazwischen zieht SkinLeben den dreien ihren Skin an (einem je Bild)
S.SPERRE = 0.8 -- so lange nach dem Aufblenden zählt kein Klick: Wer gerade noch schießt, soll nicht alles wegklicken
S.GRUPPE = { 4, 6, 8 } -- so viele Roboter stehen höchstens in der Zombie-Gruppe (je Grafikstufe)
local FUSS = 2.3 -- so hoch steht die Mitte eines Roboters über seinen Sohlen
local TIEF = 5.6 -- so weit unter dem Boden wartet er (Roboter 4,3 hoch, Hüte bis 1,2)
local SPRUNG_HOCH, SPRUNG_SEK = 1.7, 0.6
-- Fahrplan (Sekunden ab dem Aufblenden): Abfahrt der Hebebühnen für Platz 1, 2, 3 und wie lange jede fährt. Stehen nur einer oder zwei oben, rückt der Sieger vor.
S.AB, S.HUB = { 1.15, 0.55, 0.05 }, { 0.8, 0.6, 0.55 }
S.KRONE = 0.55 -- so lange fällt die Krone
S.NAH, S.WEITER = 0.25, 2.15 -- so viele Sekunden nach der Abfahrt des Siegers fährt die Kamera an ihn heran und wieder zurück

type Zug = { ab: number, geste: string, sprung: boolean }
type Stueck = { teil: BasePart, cf: CFrame }
type Held = { figur: Model, wurzel: BasePart, stand: CFrame, licht: SpotLight?, schild: any, ab: number, da: boolean, zuege: { Zug }, nr: number, sprungAb: number, hoch: boolean,
	hubAb: number, hubSek: number, tief: number, block: { Stueck }, oben: boolean, y: number, dampf: ParticleEmitter? }
type Strahl = { ende: Attachment, fuss: Vector3, saat: number }
type Fan = { kern: BasePart, ort: CFrame, saat: number }
type Pegel = { teil: BasePart, ort: CFrame, breit: number, saat: number }
-- podest: aus der Endmeldung { id, farbe, arm, skin, hut, au (Aura), wi, g (Geste) }; tafel: Zeilen der Punktetafel; ende: Überschrift; leistung: Punktetext zu einer Zeile
export type Wahl = { podest: { any }, tafel: { any }, uid: number, modus: string, ende: { titel: string, unter: string, farbe: Color3 }, leistung: (any) -> string,
	zu: (number) -> (), auf: (number, number?) -> (), ton: ((string, number?, number?) -> any)?, danach: () -> () }
type Lauf = { o: Wahl, seit: number, buehne: Folder?, bild: Frame?, helden: { Held }, strahlen: { Strahl }, regen: { ParticleEmitter }, kanonen: { ParticleEmitter }, kamera: boolean, offenAb: number, halb: number, blick: number, fern: number,
	fertig: boolean, verbindung: RBXScriptConnection?, ton: Color3, gruppe: boolean, fans: { Fan }, pegel: { Pegel }, lauf: { BasePart }, laufNr: number, kranz: BasePart?, kranzStrahlen: { Beam }, grund: PointLight?, streifen: { { teil: BasePart, farbe: Color3 } },
	fontaenen: { ParticleEmitter }, raketen: { ParticleEmitter }, raketeNr: number, welle: ParticleEmitter?, krone: BasePart?, kroneHoch: number, turm: number, kroneDa: boolean, funkeln: ParticleEmitter?, knallAb: number, sieger: number, hell: number, blitz: Frame?, karte: Frame?, karteAuf: boolean?, ruhig: boolean }
local lauf: Lauf? = nil

-- ---------- Bausteine ----------
local function teil(eltern: Instance, name: string, groesse: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, form: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if form then p.Shape = form end
	p.Size = groesse
	p.CFrame = CF(S.ORT) * cf
	p.Color, p.Material = farbe, mat
	p.Parent = eltern
	return p
end
-- hängt starr an einem anderen Teil: Bewegt wird dann nur noch das eine
local function dran(kern: BasePart, name: string, groesse: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, form: Enum.PartType?): Part
	local p = teil(kern, name, groesse, CF(-S.ORT) * kern.CFrame * cf, farbe, mat, form)
	p.Anchored, p.Massless = false, true
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0 = kern, p, cf
	w.Parent = p
	return p
end
local function punkt(eltern: BasePart, ort: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Position = ort
	a.Parent = eltern
	return a
end
local function kurve(...: number): NumberSequence
	local a, k = { ... }, {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
-- Teilchen; eig = weitere Eigenschaften
local function teilchen(eltern: Instance, name: string, bild: string, farbe: Color3, eig: { [string]: any }): ParticleEmitter
	local e: any = Instance.new("ParticleEmitter")
	e.Name, e.Enabled, e.Texture, e.Color, e.Rate = name, false, bild, ColorSequence.new(farbe), 0
	for k, v in eig do e[k] = v end
	e.Parent = eltern
	return e
end
-- Konfetti: kleine Blättchen, die taumeln und fallen
local function konfetti(eltern: BasePart, farbe: Color3, tempo: number, streu: number, fall: number, leben: number): ParticleEmitter
	return teilchen(eltern, "Konfetti", "rbxasset://textures/particles/SquareParticle.png", farbe, { Size = NumberSequence.new(0.2), Transparency = kurve(0, 0, 0.85, 0, 1, 1), Lifetime = NumberRange.new(leben * 0.7, leben),
		Speed = NumberRange.new(tempo * 0.55, tempo), SpreadAngle = Vector2.new(streu, streu), Acceleration = V(0, fall, 0), Drag = 1.2, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-320, 320), LightEmission = 0.35, LightInfluence = 0.3 })
end
local function weich(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
-- 0 → 1 mit kleinem Überschwingen am Ende
local function schwung(k: number): number
	k = math.clamp(k, 0, 1) - 1
	return 1 + 2.1 * k * k * k + 1.1 * k * k
end
local function menge(n: number): number
	return if Leistung.stufe >= 3 then n elseif Leistung.stufe == 2 then math.ceil(n * 0.6) else math.ceil(n * 0.4)
end

-- ---------- Halle ----------
-- Rundum geschlossen: So sieht es bei Tag- und Nachtkarten gleich aus, ohne dass jemand am Licht des Servers dreht
local WAND_R, WAND_H = 26, 24
local STUFEN = { { x = 0, h = 3.7, farbe = GOLD }, { x = 5.8, h = 2.75, farbe = SILBER }, { x = -5.8, h = 2.15, farbe = BRONZE } } -- im Bild von links: 2 – 1 – 3
local PLATTE = 0.36 -- so hoch liegt die Platte, aus der die Stufen fahren
local CYAN, PINK, GRUEN = rgb(61, 214, 255), rgb(255, 84, 150), rgb(120, 255, 140)
local DUNKEL = rgb(15, 18, 31)

-- Lichtband flach auf dem Boden: der Widerschein einer Leuchte im blanken Boden (nach = Richtung, in die er ausläuft)
local function widerschein(anker: BasePart, von: Vector3, nach: Vector3, breit: number, farbe: Color3, stark: number)
	local r = (nach - von).Unit
	local quer = V(0, 1, 0):Cross(r)
	local a, b = punkt(anker, von), punkt(anker, nach)
	a.CFrame, b.CFrame = CFrame.fromMatrix(von, r, quer), CFrame.fromMatrix(nach, r, quer)
	W.neu("Beam", { Name = "Widerschein", Attachment0 = a, Attachment1 = b, Width0 = breit, Width1 = breit * 1.8, FaceCamera = false, Segments = 1, Color = ColorSequence.new(farbe), Transparency = kurve(0, 1 - stark, 1, 1), LightEmission = 1, LightInfluence = 0 }, anker)
end

-- Zuschauer vor der Bühne: dunkle kleine Roboter mit Leuchtstäben, die wippen und beim Sieger hochspringen
local function publikum(b: Lauf, f: Folder)
	local n = if Leistung.stufe >= 3 then 15 elseif Leistung.stufe == 2 then 9 else 0
	local farben = { b.ton, CYAN, PINK, GRUEN, GOLD }
	for i = 1, n do
		local reihe = i % 2
		local ort = CF(-8.6 + 17.2 * (i - 1) / (n - 1) + sin(i * 7.3) * 0.35, 0, -7.1 - reihe * 1.5) * WINKEL(0, PI + sin(i * 3.1) * 0.2, 0)
		local g = 0.6 + 0.07 * sin(i * 5.7) + reihe * 0.05
		local kern = teil(f, "Fan", V(1.5 * g, 1.6 * g, 1.6 * g), ort * CF(0, 1.4 * g, 0) * LIEGT, rgb(22, 26, 42), GLATT, WALZE)
		local hoch = LIEGT:Inverse()
		dran(kern, "Fan", V(1.35, 1.35, 1.35) * g, hoch * CF(0, 1.45 * g, 0), rgb(26, 31, 50), GLATT, KUGEL)
		dran(kern, "Fan", V(0.1, 0.7, 0.1) * g, hoch * CF(0.2 * g, 2.35 * g, 0), rgb(26, 31, 50), GLATT)
		for _, x in { -1, 1 } do
			local arm = hoch * CF(0.95 * g * x, 0.35 * g, 0) * WINKEL(0, 0, -0.42 * x)
			dran(kern, "Fan", V(0.36, 1.5, 0.36) * g, arm * CF(0, 0.6 * g, 0), rgb(22, 26, 42), GLATT)
			if (i + (x + 1) // 2) % 2 == 0 then dran(kern, "Leuchtstab", V(0.17, 1.25, 0.17) * g, arm * CF(0, 1.85 * g, 0) * WINKEL(0, 0, -0.3 * x), farben[i % #farben + 1], NEON) end
		end
		table.insert(b.fans, { kern = kern, ort = kern.CFrame, saat = i * 1.7 })
	end
end

local function halle(b: Lauf): Folder
	local stufe, ton = Leistung.stufe, b.ton
	local glut = if ton == W.AKZENT then GOLD else ton -- Strahlen hinter dem Sieger, Druckwelle
	local f = Instance.new("Folder")
	f.Name = "Siegerbuehne"
	local wand = rgb(21, 26, 45)
	teil(f, "Boden", V(1, 2 * WAND_R + 2, 2 * WAND_R + 2), CF(0, -0.5, 0) * LIEGT, rgb(16, 19, 33), GLATT, WALZE).Reflectance = 0.04
	teil(f, "Ring", V(0.1, 25, 25), CF(0, 0.02, 0) * LIEGT, ton, NEON, WALZE)
	teil(f, "Kreis", V(0.14, 24.4, 24.4), CF(0, 0.03, 0) * LIEGT, rgb(24, 29, 49), GLATT, WALZE)
	teil(f, "Decke", V(1, 2 * WAND_R + 2, 2 * WAND_R + 2), CF(0, WAND_H + 0.5, 0) * LIEGT, DUNKEL, GLATT, WALZE).CastShadow = true
	local anker = teil(f, "Anker", V(1, 1, 1), CF(), DUNKEL, GLATT)
	anker.Transparency = 1
	for i = 0, 11 do
		local dreh = WINKEL(0, i * PI / 6, 0)
		teil(f, "Wand", V(14.1, WAND_H, 1), dreh * CF(0, WAND_H / 2, WAND_R + 0.5), wand, GLATT).CastShadow = true
		-- Leuchtstreifen nur dort, wo die Kamera hinschaut (0 = genau hinter dem Treppchen)
		if (i <= 3 or i >= 8) and (stufe >= 2 or i % 2 == 0) then
			local farbe = if i % 2 == 0 then ton else CYAN
			local kante = dreh * WINKEL(0, PI / 12, 0)
			table.insert(b.streifen, { teil = teil(f, "Streifen", V(0.45, WAND_H, 0.4), kante * CF(0, WAND_H / 2, WAND_R + 0.6), farbe:Lerp(SCHWARZ, 0.75), NEON), farbe = farbe })
			if stufe >= 2 then widerschein(anker, (kante * CF(0, 0.06, WAND_R - 0.2)).Position, (kante * CF(0, 0.06, WAND_R - 9)).Position, 1, farbe, 0.4) end
		end
	end
	-- Pegelbalken an der Wand hinter dem Treppchen: Sie zappeln wie zur Musik
	if stufe >= 2 then
		for i = -2, 2 do
			for j = -2, 2 do
				local ort = WINKEL(0, i * PI / 6 + j * 0.094, 0) * CF(0, 0, WAND_R - 0.35)
				local mitte = math.abs(i * 5 + j) / 12
				table.insert(b.pegel, { teil = teil(f, "Pegel", V(1.7, 1, 0.3), ort * CF(0, 0.5, 0), ton:Lerp(if ton == W.AKZENT then rgb(255, 170, 50) else CYAN, mitte):Lerp(SCHWARZ, 0.35), NEON), ort = CF(S.ORT) * ort, breit = 1.7, saat = (i * 5 + j) * 1.37 })
			end
		end
	end
	-- Lichtkranz und Strahlen hinter dem Sieger
	teil(f, "Schein", V(0.3, 11, 11), CF(0, 8.4, 5.4) * ACHSE_Z, ton, NEON, WALZE)
	teil(f, "Scheibe", V(0.3, 10.3, 10.3), CF(0, 8.4, 5.2) * ACHSE_Z, rgb(24, 29, 50), METALL, WALZE)
	teil(f, "Innenring", V(0.3, 8.5, 8.5), CF(0, 8.4, 5.1) * ACHSE_Z, glut:Lerp(WEISS, 0.4), NEON, WALZE)
	teil(f, "Innenscheibe", V(0.3, 8.2, 8.2), CF(0, 8.4, 5) * ACHSE_Z, rgb(17, 21, 38), METALL, WALZE)
	local kranz = teil(f, "Strahlenkranz", V(1, 1, 1), CF(0, 8.4, 6.6), DUNKEL, GLATT)
	kranz.Transparency = 1
	b.kranz = kranz
	for i = 1, if stufe >= 3 then 14 elseif stufe == 2 then 10 else 6 do
		local w = i * 2 * PI / (if stufe >= 3 then 14 elseif stufe == 2 then 10 else 6)
		local innen, aussen = punkt(kranz, V()), punkt(kranz, V())
		innen.CFrame, aussen.CFrame = WINKEL(0, 0, w) * CF(4.2, 0, 0), WINKEL(0, 0, w) * CF(19, 0, 0)
		table.insert(b.kranzStrahlen, W.neu("Beam", { Name = "Strahl", Attachment0 = innen, Attachment1 = aussen, Width0 = 0.9, Width1 = 5, FaceCamera = false, Segments = 1, Color = ColorSequence.new(glut:Lerp(WEISS, 0.3), glut),
			Transparency = kurve(0, 0.45, 0.5, 0.78, 1, 1), LightEmission = 1, LightInfluence = 0, Brightness = 0 }, kranz))
	end

	-- Lauflicht rund um die Bühne
	if stufe >= 2 then
		for i = 1, 36 do
			local w = i * PI / 18
			table.insert(b.lauf, teil(f, "Lauflicht", V(0.36, 0.2, 0.36), CF(sin(w) * 12.35, 0.12, cos(w) * 12.35) * WINKEL(0, w, 0), rgb(70, 60, 40), NEON))
		end
	end
	-- Scheinwerfer: Lampen am Gestänge hinten, ihre Lichtkegel suchen erst und wandern dann über die Bühne; am Boden leuchten vier weitere nach oben
	teil(f, "Gestaenge", V(30, 0.4, 0.4), CF(0, 16, 10), rgb(60, 68, 90), METALL, WALZE)
	teil(f, "Gestaenge", V(30, 0.25, 0.25), CF(0, 17, 10), rgb(60, 68, 90), METALL, WALZE)
	local function kegel(oben: Vector3, unten: Vector3, w0: number, w1: number, farbe: Color3, durch: number, saat: number)
		local s = W.neu("Beam", { Name = "Lichtkegel", Attachment0 = punkt(anker, oben), Attachment1 = punkt(anker, unten), Width0 = w0, Width1 = w1, FaceCamera = true, Segments = 1, Color = ColorSequence.new(farbe), Transparency = kurve(0, durch, 1, 1), LightEmission = 1, LightInfluence = 0 }, anker)
		table.insert(b.strahlen, { ende = s.Attachment1, fuss = unten, saat = saat })
	end
	local lampen = if stufe >= 3 then 6 elseif stufe == 2 then 4 else 0
	for i = 1, lampen do
		local x = (i - (lampen + 1) / 2) * 27 / lampen
		teil(f, "Lampe", V(1.1, 1.1, 1.1), CF(x, 15.6, 9.7), rgb(255, 250, 230), NEON, KUGEL)
		kegel(V(x, 15.6, 9.7), V(x * 0.55, 0.4, -4), 0.9, 5.5, if i % 2 == 0 then ton:Lerp(WEISS, 0.4) else rgb(150, 220, 255), 0.66, i * 1.9)
	end
	if stufe >= 3 then
		for i, x in { -12.5, -8.5, 8.5, 12.5 } do
			teil(f, "Bodenlampe", V(0.5, 0.9, 0.9), CF(x, 0.25, 7.5) * LIEGT, WEISS, NEON, WALZE)
			kegel(V(x, 0.4, 7.5), V(x * 1.25, 19, 11), 0.7, 4.6, if i % 2 == 0 then CYAN else ton, 0.62, 20 + i * 2.3)
		end
	end
	local grund: PointLight = W.neu("PointLight", { Name = "Grundlicht", Range = 30, Brightness = 0.12, Color = rgb(210, 225, 255), Shadows = false }, punkt(anker, V(0, 8, -11))) -- von vorn, damit man die Gesichter sieht
	b.grund = grund

	-- Konfetti: zwei Kanonen links und rechts, auf Mittel und Hoch rieselt es dazu von oben
	local bunt = { GOLD, rgb(61, 252, 255), rgb(255, 90, 160), GRUEN }
	for i = -1, 1, 2 do
		local k = teil(f, "Kanone", V(1, 1.6, 1), CF(i * 10.5, 0.8, -2.5) * WINKEL(-0.12, 0, i * 0.3), rgb(60, 68, 90), METALL)
		for j, farbe in bunt do
			if stufe >= 2 or j % 2 == (i + 1) / 2 then table.insert(b.kanonen, konfetti(k, farbe, 34, 17, -17, 3.4)) end
		end
	end
	if stufe >= 2 then
		local wolke = teil(f, "Wolke", V(22, 0.2, 10), CF(0, 15, 0), DUNKEL, GLATT)
		wolke.Transparency = 1
		for _, farbe in bunt do
			local e = konfetti(wolke, farbe, 4, 40, -2.6, 6)
			e.EmissionDirection = Enum.NormalId.Bottom
			table.insert(b.regen, e)
		end
	end
	-- Funkenfontänen links und rechts vom Treppchen, Feuerwerk hoch dahinter, Druckwelle am Boden
	for i, x in if stufe >= 2 then { -10.2, 10.2, -3.25, 3.25 } else { -10.2, 10.2 } do
		table.insert(b.fontaenen, teilchen(punkt(anker, V(x, 0.6, -3)), "Fontaene", GLITZER, GOLD, { Size = kurve(0, 0.42, 0.7, 0.3, 1, 0), Transparency = kurve(0, 0, 0.7, 0.2, 1, 1), Lifetime = NumberRange.new(0.6, 1), Speed = NumberRange.new(13, if i <= 2 then 21 else 15),
			SpreadAngle = Vector2.new(9, 9), Acceleration = V(0, -27, 0), LightEmission = 1, LightInfluence = 0, RotSpeed = NumberRange.new(-200, 200) }))
	end
	for i, o in { V(-10, 13.5, 13), V(9, 15, 14), V(-4.5, 16.5, 15), V(13, 12, 11), V(-14.5, 12, 10), V(4, 17, 14) } do
		if stufe >= 2 or i <= 3 then
			table.insert(b.raketen, teilchen(punkt(anker, o), "Rakete", GLITZER, ({ GOLD, CYAN, PINK, GRUEN, rgb(255, 96, 70), rgb(255, 250, 230) })[i], { Size = kurve(0, 0.9, 0.55, 0.7, 1, 0), Transparency = kurve(0, 0, 0.6, 0.1, 1, 1), Lifetime = NumberRange.new(0.8, 1.35),
				Speed = NumberRange.new(10, 17), SpreadAngle = Vector2.new(180, 180), Drag = 3.2, Acceleration = V(0, -5, 0), LightEmission = 1, LightInfluence = 0 }))
		end
	end
	b.welle = teilchen(punkt(anker, V(0, 0.75, -1)), "Druckwelle", WELLE, glut:Lerp(WEISS, 0.3), { Size = kurve(0, 2, 1, 17), Transparency = kurve(0, 0.15, 0.6, 0.5, 1, 1), Lifetime = NumberRange.new(0.65), Speed = NumberRange.new(0.02),
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, LightEmission = 1, LightInfluence = 0 })
	if stufe >= 3 then
		local nebel = teil(f, "Nebel", V(24, 0.2, 9), CF(0, 0.3, -1), DUNKEL, GLATT)
		nebel.Transparency = 1
		local e = teilchen(nebel, "Bodennebel", RAUCH, ton:Lerp(rgb(150, 170, 220), 0.6), { Size = kurve(0, 3, 1, 7), Transparency = kurve(0, 1, 0.25, 0.9, 0.7, 0.92, 1, 1), Lifetime = NumberRange.new(4, 6), Speed = NumberRange.new(0.3, 1), SpreadAngle = Vector2.new(80, 80),
			LightEmission = 0.2, LightInfluence = 0.6, RotSpeed = NumberRange.new(-14, 14), Rotation = NumberRange.new(0, 360) })
		e.Rate, e.Enabled = 7, true
	end
	return f
end

-- Name (der eigene mit „(du)“) und Leistung anschreiben: Beides wechselt mit der Sprache, der Name selbst wird nie übersetzt
local function beschriften(name: any, punkte: any, zeile: any, o: Wahl, kurz: boolean?)
	Text.fest(name, function() return tostring(zeile.name) .. (if zeile.uid == o.uid then " " .. Sprache.t("(du)") else "") end)
	Goldschild.podest(name, zeile.uid)
	if punkte then Text.fest(punkte, function()
		local t = o.leistung(zeile)
		return Sprache.t(if kurz then string.match(t, "^(.-)  ·  ") or t else t)
	end) end
end

-- ---------- Treppchen ----------
-- Jede Stufe ist eine Hebebühne: Ihre Teile stehen in einer Liste, S.bild fährt sie hoch. Vorn trägt sie eine Leuchttafel mit Platz, Name und Leistung.
local function leuchttafel(block: BasePart, i: number, farbe: Color3, h: number, zeile: any, o: Wahl): any
	local sg: any = W.neu("SurfaceGui", { AutoLocalize = false, Name = "Tafel", Face = Enum.NormalId.Front, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 44, LightInfluence = 0, Brightness = 1.35, ClipsDescendants = true, Enabled = false }, block)
	local meins = zeile.uid == o.uid
	local rahmenF = W.neu("Frame", { Name = "Feld", BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, (0.24 + (h - 0.2 - PLATTE - 0.1)) / 2 / (h - 0.2)), Size = UDim2.new(1, -30, (h - 0.54 - PLATTE) / (h - 0.2), 0) }, sg)
	W.rund(rahmenF, 12)
	W.neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(farbe:Lerp(rgb(12, 14, 26), 0.62), farbe:Lerp(rgb(8, 10, 19), 0.88)) }, rahmenF)
	local rand = W.strich(rahmenF, WEISS, 3)
	W.neu("UIGradient", { Name = "Lauf", Rotation = 0, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, farbe:Lerp(SCHWARZ, 0.45)), ColorSequenceKeypoint.new(0.5, farbe:Lerp(WEISS, 0.55)), ColorSequenceKeypoint.new(1, farbe:Lerp(SCHWARZ, 0.45)) }) }, rand)
	local function schrift(name: string, t: string, x: number, y: number, bx: number, by: number, c: Color3, schriftart: Enum.Font, links: boolean?): any
		local l = W.neu("TextLabel", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(bx, by), Text = t, TextScaled = true, Font = schriftart, TextColor3 = c, TextXAlignment = if links then Enum.TextXAlignment.Left else Enum.TextXAlignment.Center }, rahmenF)
		l:SetAttribute("Fest", true)
		return l
	end
	-- Hohe Stufe: große Zahl oben, Name darunter; niedrige: Zahl links, Name rechts daneben
	local ton = if meins then rgb(255, 128, 120) else WEISS
	local nr = if i == 1 then schrift("Nr", "1", 0.3, 0.03, 0.4, 0.48, WEISS, W.TITEL) else schrift("Nr", tostring(i), 0.03, 0.06, 0.24, 0.88, WEISS, W.TITEL)
	W.neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(WEISS, farbe) }, nr)
	if i == 1 then
		beschriften(schrift("Wer", "", 0.05, 0.5, 0.9, 0.26, ton, W.FETT), schrift("Punkte", "", 0.05, 0.75, 0.9, 0.2, farbe:Lerp(WEISS, 0.35), W.FETT), zeile, o)
	else
		beschriften(schrift("Wer", "", 0.29, 0.1, 0.67, 0.45, ton, W.FETT, true), schrift("Punkte", "", 0.29, 0.56, 0.67, 0.34, farbe:Lerp(WEISS, 0.35), W.FETT, true), zeile, o)
	end
	return sg
end
local function treppchen(b: Lauf, f: Folder, wer: { { e: any, zeile: any } }): { { stuecke: { Stueck }, tafel: any, dampf: ParticleEmitter? } }
	teil(f, "Platte", V(18.8, PLATTE, 6.8), CF(0, PLATTE / 2, 0), rgb(34, 40, 62), METALL)
	teil(f, "Plattenlicht", V(19, 0.12, 7), CF(0, 0.12, 0), b.ton, NEON)
	local l = {}
	for i = 1, math.min(3, #wer) do
		local st = STUFEN[i]
		local h, x = st.h, st.x
		-- Luke im Boden: dunkler Schacht mit leuchtendem Rahmen
		teil(f, "Schacht", V(5.62, 0.04, 5.32), CF(x, PLATTE, 0), rgb(4, 5, 10), GLATT)
		for _, k in { { 0, 2.72, 5.7, 0.12 }, { 0, -2.72, 5.7, 0.12 }, { 2.86, 0, 0.12, 5.5 }, { -2.86, 0, 0.12, 5.5 } } do
			teil(f, "Lukenrand", V(k[3], 0.1, k[4]), CF(x + k[1], PLATTE + 0.03, k[2]), st.farbe, NEON)
		end
		local stuecke: { Stueck } = {}
		local function auf(p: Part): Part
			table.insert(stuecke, { teil = p, cf = p.CFrame })
			p.CFrame -= V(0, h + TIEF, 0)
			return p
		end
		local block = auf(teil(f, "Stufe" .. i, V(5.5, h - 0.2, 5.2), CF(x, (h - 0.2) / 2, 0), st.farbe:Lerp(rgb(20, 24, 40), 0.72), METALL))
		auf(teil(f, "Kante" .. i, V(5.72, 0.16, 5.42), CF(x, h - 0.32, 0), st.farbe, NEON))
		auf(teil(f, "Tritt" .. i, V(5.6, 0.24, 5.3), CF(x, h - 0.12, 0), st.farbe:Lerp(rgb(40, 46, 70), 0.62), METALL)).Reflectance = 0.08
		if Leistung.stufe >= 2 then
			for _, e in { { -2.68, -2.53 }, { 2.68, -2.53 } } do auf(teil(f, "Saeule" .. i, V(0.3, h - 0.4, 0.3), CF(x + e[1], (h - 0.4) / 2, e[2]), st.farbe:Lerp(SCHWARZ, 0.12), METALL)).Reflectance = 0.15 end
		end
		widerschein(f:FindFirstChild("Anker") :: BasePart, V(x, 0.07, -3.6), V(x, 0.07, -8.5), 4.6, st.farbe, 0.3)
		local dampf = if Leistung.stufe >= 2 then teilchen(punkt(f:FindFirstChild("Anker") :: BasePart, V(x, PLATTE + 0.2, -1.5)), "Dampf" .. i, RAUCH, rgb(225, 232, 246), { Size = kurve(0, 0.8, 1, 3.6), Transparency = kurve(0, 0.62, 0.4, 0.75, 1, 1), Lifetime = NumberRange.new(0.55, 1),
			Speed = NumberRange.new(5, 9), SpreadAngle = Vector2.new(85, 85), Drag = 2.5, LightEmission = 0.25, LightInfluence = 0.7, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60) }) else nil
		table.insert(l, { stuecke = stuecke, tafel = leuchttafel(block, i, st.farbe, h, wer[i].zeile, b.o), dampf = dampf })
	end
	return l
end

-- Zombie-Gruppe: vorn bis zu vier, die anderen eine Stufe höher dahinter; der Beste steht in der Mitte
local function gruppenPlatz(i: number, anzahl: number): Vector3
	local vorn = math.min(4, anzahl)
	local n, j = if i <= vorn then vorn else anzahl - vorn, if i <= vorn then i else i - vorn
	local x = (if j % 2 == 0 then 1 else -1) * (j // 2) - (if n % 2 == 0 then 0.5 else 0)
	return V(x * 4.2, if i <= vorn then 1 else 2.6, if i <= vorn then -1 else 3.8)
end
local function gruppenBuehne(f: Folder, anzahl: number, ton: Color3)
	for reihe = 1, if anzahl > 4 then 2 else 1 do
		local n = if reihe == 1 then math.min(4, anzahl) else anzahl - 4
		local breit = if reihe == 1 then math.max(n, math.min(4, anzahl)) * 4.2 + 2 else n * 4.2 + 1.6
		local h, z = if reihe == 1 then 1 else 2.6, if reihe == 1 then -1 else 3.8
		teil(f, "Stufe" .. reihe, V(breit, h, 4.8), CF(0, h / 2, z), rgb(38, 45, 68), METALL)
		teil(f, "Kante" .. reihe, V(breit + 0.2, 0.18, 5), CF(0, h - 0.3, z), ton, NEON)
	end
	for i = 1, anzahl do
		local p = gruppenPlatz(i, anzahl)
		teil(f, "Lukenrand", V(0.06, 3.1, 3.1), CF(p + V(0, 0.02, 0)) * LIEGT, ton, NEON, WALZE)
		teil(f, "Schacht", V(0.08, 2.8, 2.8), CF(p + V(0, 0.03, 0)) * LIEGT, rgb(10, 14, 20), GLATT, WALZE)
	end
end

-- Die Krone des Siegers (HutBau.krone) wartet unter dem Boden; S.bild lässt sie fallen. Wer schon eine Krone als Hut trägt, bekommt keine zweite, nur das Funkeln.
local function krone(b: Lauf, f: Folder, hut: number, skin: number, kopf: BasePart?)
	local hoch = SkinBild.kroneHoch(hut, skin)
	local an: BasePart? = kopf
	if hoch then
		local kern = HutBau.krone(Leistung.stufe >= 2)
		kern.CFrame = CF(S.ORT - V(0, 30, 0))
		kern.Parent = f
		b.krone, b.kroneHoch = kern, hoch
		an = kern
	end
	if an then
		b.funkeln = teilchen(punkt(an, V(0, if hoch then 0.2 else 1.1, 0)), "Kronenglanz", GLITZER, rgb(255, 236, 160), { Size = kurve(0, 0, 0.3, 0.5, 1, 0), Lifetime = NumberRange.new(0.5, 0.9), Speed = NumberRange.new(1.2, 3), SpreadAngle = Vector2.new(180, 180), LightEmission = 1, LightInfluence = 0, LockedToPart = false, RotSpeed = NumberRange.new(-120, 120) })
	end
end

-- ---------- Ein Roboter ----------
-- Gebaut wie im Match; ohne Humanoid und ohne Physik wie die Besucher der Lobby. Er gehört direkt in den Workspace: Dort finden ihn Regung und SkinLeben.
local function held(b: Lauf, e: any, zeile: any, stand: CFrame, tief: boolean, hubAb: number, hubSek: number, zuege: { Zug }, buehne: { stuecke: { Stueck }, tafel: any, dampf: ParticleEmitter? }?, boden: number)
	local o = b.o
	local akzent: Color3 = zeile.farbe or W.AKZENT
	local f = Bau.roboter({ name = "Sieger", farbe = e.farbe or akzent, akzent = akzent, arm = e.arm, hut = e.hut, skin = e.skin, aura = e.au, waffe = e.wi, team = o.modus == "tdm" or o.modus == "rk", schlicht = Leistung.stufe <= 1 })
	Lack.auf(f:FindFirstChild("Waffe"), tonumber(e.lack) or 0) -- mit dem Lack, den er im Match trug
	local hum = f:FindFirstChildOfClass("Humanoid")
	if hum then hum:Destroy() end
	for _, t in f:GetDescendants() do
		if t:IsA("BasePart") then t.CanCollide, t.CanQuery, t.CanTouch = false, false, false end
	end
	local wurzel = f.PrimaryPart :: BasePart
	wurzel.Anchored = true
	local runter = boden + TIEF
	f:PivotTo(stand - V(0, runter, 0))
	local schild: any = if buehne then buehne.tafel else nil
	if not schild then
		-- Gruppe: Name und Leistung schweben über dem Kopf (in zwei Reihen bei der vorderen vor den Füßen, sonst verdeckten sie die hintere). Größe in Studs: passt auf
		-- jeden Bildschirm. Sie hängen an einem festen Punkt und hüpfen nicht mit.
		local ort = teil(b.buehne :: Folder, "Namensort", V(0.2, 0.2, 0.2), CF(stand.Position - S.ORT + (if tief then V(0, -2.9, -2.4) else V(0, 3.6, 0))), SCHWARZ, GLATT)
		ort.Transparency = 1
		local meins = zeile.uid == o.uid
		schild = W.neu("BillboardGui", { AutoLocalize = false, Name = "Schild", Adornee = ort, Size = UDim2.fromScale(4.1, 1.3), AlwaysOnTop = true, LightInfluence = 0, Enabled = false }, ort)
		local platte = W.neu("Frame", { Name = "Feld", BackgroundColor3 = rgb(14, 18, 31), BackgroundTransparency = 0.3, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1) }, schild)
		W.neu("UICorner", { CornerRadius = UDim.new(0.24, 0) }, platte)
		W.strich(platte, if meins then W.AKZENT else akzent:Lerp(WEISS, 0.25), 1.5, 0.25)
		local function schrift(name: string, y: number, h: number, farbe: Color3): any
			return W.neu("TextLabel", { Name = name, BackgroundTransparency = 1, Position = UDim2.fromScale(0.05, y), Size = UDim2.fromScale(0.9, h), Text = "", TextScaled = true, Font = W.FETT, TextColor3 = farbe, TextStrokeTransparency = 0.6 }, platte)
		end
		-- Am Handy wären Punkte und Abschüsse zusammen nur 6 bis 9 Bildpunkte hoch (die Breite reicht nicht): Dort stehen nur die Punkte, dafür größer
		local kam = workspace.CurrentCamera
		local vs: Vector2 = (kam and kam.ViewportSize) or Vector2.new(1280, 720)
		local kurz = math.min(vs.X, vs.Y) < 600 and string.find(o.leistung(zeile), "  ·  ", 1, true) ~= nil
		beschriften(schrift("Wer", 0.07, 0.48, if meins then rgb(255, 128, 120) else akzent:Lerp(W.WEISS, 0.55)), schrift("Punkte", if kurz then 0.54 else 0.57, if kurz then 0.42 else 0.34, W.WEISS), zeile, o, kurz)
	end
	-- eigener Scheinwerfer von schräg vorn oben
	local von = stand.Position - S.ORT + V(2.5, 9.5, -9)
	local lampe = teil(b.buehne :: Folder, "Spot", V(0.4, 0.4, 0.4), CFrame.lookAt(von, stand.Position - S.ORT), WEISS, GLATT)
	lampe.Transparency = 1
	local licht = Instance.new("SpotLight")
	licht.Face = Enum.NormalId.Front
	licht.Angle, licht.Range = 34, 26
	-- Nachtkarten hellt die Belichtung des Servers auf: Dann strahlt der Scheinwerfer entsprechend schwächer
	licht.Brightness = 3 / 2 ^ (tonumber(Lighting.ExposureCompensation) or 0)
	licht.Color = rgb(255, 244, 222)
	licht.Shadows = Leistung.stufe >= 3
	licht.Enabled = false
	licht.Parent = lampe
	f.Parent = workspace
	table.insert(b.helden, { figur = f, wurzel = wurzel, stand = stand, licht = licht, schild = schild, ab = hubAb + hubSek * 0.78, da = false, zuege = zuege, nr = 1, sprungAb = -9, hoch = false,
		hubAb = hubAb, hubSek = hubSek, tief = runter, block = if buehne then buehne.stuecke else {}, oben = false, y = -runter, dampf = if buehne then buehne.dampf else nil })
end

-- Wer steht vorn? Zu jedem Eintrag der Endmeldung die Zeile der Tafel. Passen nicht alle hin, ist man selbst trotzdem dabei.
local function auswahl(o: Wahl): { { e: any, zeile: any } }
	local l: { { e: any, zeile: any } } = {}
	for _, e in o.podest do
		if type(e) ~= "table" then continue end
		for _, z in o.tafel do
			if z.id == e.id then table.insert(l, { e = e, zeile = z }) end
		end
	end
	local hoechstens = if o.modus == "zm" then S.GRUPPE[math.clamp(Leistung.stufe, 1, 3)] else 3
	while #l > hoechstens do
		local weg = #l
		if l[weg].zeile.uid == o.uid then weg -= 1 end
		table.remove(l, weg)
	end
	return l
end

-- ---------- Bild davor ----------
local gui: ScreenGui? = nil
local function balkenOrt(oben: boolean, weg: number): UDim2
	return UDim2.new(0, -Vollbild.links, if oben then -weg else 1 + weg, if oben then -Vollbild.oben else Vollbild.unten)
end
local function rahmen(b: Lauf, wer: { { e: any, zeile: any } }): Frame
	local g = gui
	if not g then
		g = W.neu("ScreenGui", { AutoLocalize = false, Name = "BlechduellSieger", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 6 }, Players.LocalPlayer:WaitForChild("PlayerGui"))
		Text.beobachten(g :: ScreenGui)
		gui = g
	end
	local e = b.o.ende
	local f: Frame = W.neu("Frame", { Name = "Ehrung", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Visible = false })
	-- zwei Kinobalken, die zum Bild hin weich auslaufen
	local function balken(name: string, oben: boolean, h: number): Frame
		-- bis an den Rand des Geräts, auch neben der Aussparung eines Handys
		local k = W.neu("Frame", { Name = name, BackgroundColor3 = rgb(6, 8, 15), BorderSizePixel = 0, AnchorPoint = Vector2.new(0, if oben then 0 else 1), Position = balkenOrt(oben, 0), Size = UDim2.new(1, Vollbild.links + Vollbild.rechts, h, if oben then Vollbild.oben else Vollbild.unten) }, f)
		W.neu("UIGradient", { Rotation = if oben then 90 else -90, Transparency = kurve(0, 0.05, 0.62, 0.22, 1, 1) }, k)
		return k
	end
	local oben, unten = balken("Oben", true, 0.24), balken("Unten", false, 0.075)
	local titel = W.text(oben, e.titel, UDim2.fromScale(0.5, 0.29), UDim2.fromScale(0.8, 0.46), 68, WEISS, 3)
	titel.Name, titel.Font, titel.AnchorPoint = "Titel", W.TITEL, Vector2.new(0.5, 0.5) -- knallt aus der Mitte ins Bild
	-- Schrift mit Verlauf, über die ein heller Streif zieht
	local verlauf = W.neu("UIGradient", { Name = "Glanz", Rotation = 20, Offset = Vector2.new(-1, 0), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, e.farbe), ColorSequenceKeypoint.new(0.42, e.farbe), ColorSequenceKeypoint.new(0.5, WEISS), ColorSequenceKeypoint.new(0.58, e.farbe), ColorSequenceKeypoint.new(1, e.farbe) }) }, titel)
	W.neu("UIStroke", { Name = "Kontur", Color = e.farbe:Lerp(rgb(8, 9, 18), 0.78), Thickness = 3, Transparency = 0.1 }, titel)
	local unter = W.text(oben, e.unter, UDim2.fromScale(0.1, 0.53), UDim2.fromScale(0.8, 0.18), 22, W.WEISS, 3)
	unter.Name = "Unter"
	unter:SetAttribute("Fest", true) -- schon übersetzt (Ansage.endeBild), der Name des Siegers bleibt, wie er ist
	verlauf:SetAttribute("Lauf", true)
	-- Womit geht es weiter? Handy: tippen; Controller: A; sonst Klick oder Leertaste
	local ok, art = pcall(function() return UIS:GetLastInputType().Name end)
	local pad = ok and type(art) == "string" and string.find(art, "Gamepad", 1, true) ~= nil
	local touch = UIS.TouchEnabled and not UIS.MouseEnabled
	W.text(unten, if touch then "Tippen: weiter" elseif pad then "A: weiter" else "Klick oder Leertaste: weiter", UDim2.new(0.2, 0, 0.36, -0.36 * Vollbild.unten), UDim2.new(0.6, 0, 0.5, -0.5 * Vollbild.unten), 16, W.GRAU, 3).Name = "Tipp"
	-- Bauchbinde: Während die Kamera nah am Sieger ist, stehen unten links Platz, Name und Leistung
	local sieger = wer[1]
	if not b.gruppe then
		local farbe = STUFEN[1].farbe
		local karte: Frame = W.neu("Frame", { Name = "Bauchbinde", BackgroundColor3 = WEISS, BackgroundTransparency = 0.1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(-0.6, 0.86), Size = UDim2.fromScale(0.4, 0.15), Visible = false, ZIndex = 3 }, f)
		W.neu("UISizeConstraint", { MaxSize = Vector2.new(460, 104), MinSize = Vector2.new(236, 52) }, karte)
		W.neu("UICorner", { CornerRadius = UDim.new(0.18, 0) }, karte)
		W.neu("UIGradient", { Color = ColorSequence.new(farbe:Lerp(rgb(12, 14, 26), 0.42), rgb(12, 15, 27)), Transparency = kurve(0, 0, 0.7, 0.12, 1, 0.5) }, karte)
		W.neu("UIGradient", { Transparency = kurve(0, 0, 1, 0.75) }, W.strich(karte, farbe, 2))
		local muenze = W.neu("Frame", { Name = "Muenze", BackgroundColor3 = WEISS, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0.035, 0.5), Size = UDim2.fromScale(0.72, 0.72), ZIndex = 4 }, karte)
		W.neu("UIAspectRatioConstraint", { AspectRatio = 1, DominantAxis = Enum.DominantAxis.Height, AspectType = Enum.AspectType.ScaleWithParentSize }, muenze)
		W.kreis(muenze)
		W.neu("UIGradient", { Rotation = 60, Color = ColorSequence.new(rgb(255, 240, 176), rgb(214, 138, 24)) }, muenze)
		W.strich(muenze, rgb(120, 70, 8), 2)
		local nr = W.text(muenze, "1", UDim2.fromScale(0.1, 0.1), UDim2.fromScale(0.8, 0.8), 60, rgb(92, 50, 4), 5)
		nr.Font = W.TITEL
		nr:SetAttribute("Fest", true)
		beschriften(W.text(karte, "", UDim2.fromScale(0.24, 0.12), UDim2.fromScale(0.72, 0.44), 34, WEISS, 4, true), nil, sieger.zeile, b.o)
		local kopf = tonumber(sieger.e.hs) or 0
		W.text(karte, b.o.leistung(sieger.zeile) .. (if kopf > 0 then "  ·  " .. kopf .. (if kopf == 1 then " Kopfschuss" else " Kopfschüsse") else ""), UDim2.fromScale(0.24, 0.57), UDim2.fromScale(0.72, 0.28), 21, farbe:Lerp(WEISS, 0.4), 4, true)
		b.karte = karte
	end
	local blitz: Frame = W.neu("Frame", { Name = "Blitz", BackgroundColor3 = rgb(255, 246, 220), BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 2 }, f)
	b.blitz = blitz
	-- unsichtbarer Knopf über allem; Modal gibt die Maus frei
	local k: TextButton = W.neu("TextButton", { Name = "Weiter", Text = "", BackgroundTransparency = 1, AutoButtonColor = false, Size = UDim2.fromScale(1, 1), Modal = true, ZIndex = 5 }, f)
	k.Activated:Connect(function() S.weiter() end)
	f.Parent = g
	Vollbild.flaeche(blitz)
	return f
end
-- Balken gleiten herein, die Überschrift knallt ins Bild
local function einblenden(f: Frame)
	f.Visible = true
	for _, n in { "Oben", "Unten" } do
		local k: any = f:FindFirstChild(n)
		local oben = n == "Oben"
		k.Position = balkenOrt(oben, 0.24)
		W.tween(k, 0.45, { Position = balkenOrt(oben, 0) }, Enum.EasingStyle.Quint)
	end
	local t: any = (f:FindFirstChild("Oben") :: any):FindFirstChild("Titel")
	W.plopp(t, 0.5, 2.4)
	task.delay(0.55, function()
		local g = t:FindFirstChild("Glanz")
		if g then W.tween(g, 0.9, { Offset = Vector2.new(1, 0) }, Enum.EasingStyle.Sine) end
	end)
end
-- Menü und Kampfanzeige (Gui.luau) sind solange weg; sie laufen dahinter normal weiter
local function menue(da: boolean)
	local g = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("Blechduell")
	if g and g:IsA("ScreenGui") then g.Enabled = da end
	Glas.schauen(not da)
	Hud.chat("ehrung", not da)
end

-- ---------- Ablauf ----------
function S.laeuft(): boolean
	return lauf ~= nil
end

-- Alles weg, sofort. Darf jederzeit und beliebig oft gerufen werden (Match beginnt neu, Lobby, Fehler); die Kamera holt sich Main.client.luau im nächsten Bild zurück.
function S.zu()
	local b = lauf
	if not b then return end
	lauf = nil
	b.fertig = true
	if b.verbindung then b.verbindung:Disconnect() end
	for _, h in b.helden do h.figur:Destroy() end
	if b.buehne then b.buehne:Destroy() end
	if b.bild then b.bild:Destroy() end
	menue(true)
end

-- Schluss: Die Rangliste legt sich darüber, erst dahinter wird abgeräumt
local function schluss(b: Lauf)
	if b.fertig or lauf ~= b then return end
	b.fertig = true
	if b.bild then b.bild.Visible = false end
	for _, h in b.helden do h.schild.Enabled = false end
	b.o.danach()
	task.delay(0.5, function()
		if lauf == b then S.zu() end
	end)
end

-- Überspringen (Klick, Tippen, Taste)
function S.weiter()
	local b = lauf
	if b and b.offenAb > 0 and os.clock() - b.offenAb >= S.SPERRE then schluss(b) end
end
local TASTEN: { [Enum.KeyCode]: boolean } = { [Enum.KeyCode.Space] = true, [Enum.KeyCode.Return] = true, [Enum.KeyCode.KeypadEnter] = true, [Enum.KeyCode.ButtonA] = true, [Enum.KeyCode.ButtonB] = true }

local function zug(ab: number, geste: string, sprung: boolean?): Zug
	return { ab = ab, geste = geste, sprung = sprung == true }
end
-- Wann tut wer was? Zeiten ab dem eigenen Auftritt (den Sieger sieht man danach rund 4 s, die anderen etwas länger). Der Sieger springt vor Freude, dann kommt seine Geste.
-- g: die zuletzt in der Lobby benutzte Geste (shared/Gesten.luau); kurze macht der Sieger zweimal.
local function zuege(i: number, g: any): { Zug }
	local eigen = if type(g) == "string" and Regung.GESTEN[g] then g else "tanz"
	local dauer = Regung.GESTEN[eigen]
	if i == 1 then
		return { zug(0, "jubel", true), zug(1.25, eigen), zug(1.35 + dauer, if dauer < 1.7 then eigen else "jubel") }
	end
	if i % 2 == 0 then return { zug(0, "winken"), zug(1.9, eigen), zug(2.1 + dauer, "winken") } end
	return { zug(0, "jubel", true), zug(1.4, eigen), zug(1.6 + dauer, "winken") }
end

local function aufbauen(b: Lauf)
	local o = b.o
	local wer = auswahl(o)
	local gruppe = b.gruppe
	local erster: Color3 = wer[1].zeile.farbe or GOLD
	b.ton = if gruppe then rgb(150, 230, 90) elseif o.modus == "tdm" or o.modus == "rk" then erster else W.AKZENT
	b.bild = rahmen(b, wer)
	local f = halle(b)
	b.buehne = f
	local buehnen = if gruppe then nil else treppchen(b, f, wer)
	if gruppe then gruppenBuehne(f, #wer, b.ton) end
	f.Parent = workspace
	task.wait()
	if lauf ~= b then return end
	publikum(b, f)
	-- Bildausschnitt: halbe Breite, die ins Bild muss, Blickhöhe am Ende der Fahrt, zusätzlicher Abstand
	if gruppe then b.halb, b.blick, b.fern = math.max(6, math.min(4, #wer) * 2.1 + 1.6), if #wer > 4 then 4.1 else 4.3, if #wer > 4 then 2 else 0 end
	local vor = if gruppe then 0 else ({ 0.8, 0.45, 0 })[math.min(3, #wer)] -- weniger als drei: Der Sieger kommt früher
	b.sieger = S.AB[1] - vor
	for i, w in wer do
		task.wait() -- je Bild ein Roboter: kein Ruckler
		if lauf ~= b then return end
		local st = STUFEN[i]
		local fuss = if gruppe then gruppenPlatz(i, #wer) else V(st.x, st.h, 0)
		local ort = S.ORT + fuss + V(0, FUSS, 0)
		-- leicht zur Mitte vor der Bühne gedreht, dort ist die Kamera
		local stand = CFrame.lookAt(ort, V(S.ORT.X + fuss.X * 0.45, ort.Y, S.ORT.Z - 15))
		held(b, w.e, w.zeile, stand, gruppe and #wer > 4 and i <= 4, if gruppe then 0.1 + i * 0.12 else S.AB[i] - vor, if gruppe then 0.6 else S.HUB[i], zuege(i, w.e.g), if buehnen then buehnen[i] else nil, fuss.Y)
	end
	if not gruppe then
		local erstem = b.helden[1].figur
		krone(b, f, tonumber(wer[1].e.hut) or 0, tonumber(wer[1].e.skin) or 0, erstem:FindFirstChild("Kuppel") :: BasePart?)
		-- schwebt sie über einem hohen Hut, geht die Kamera zurück und schaut höher: sonst läge sie hinter der Überschrift
		b.turm = math.max(0, b.kroneHoch - 2.6)
		b.blick, b.fern = b.blick + b.turm * 0.45, b.turm * 0.85
	end
end

-- Los geht's. false = keine Ehrung möglich (dann kommt gleich die Rangliste)
function S.start(o: Wahl): boolean
	S.zu()
	if type(o.podest) ~= "table" or #auswahl(o) == 0 then return false end
	local ruhig = false
	pcall(function() ruhig = GuiService.ReducedMotionEnabled == true end) -- wer in Roblox „weniger Bewegung“ einstellt, bekommt kein Wackeln und keinen Blitz
	local b: Lauf = { o = o, seit = os.clock(), buehne = nil, bild = nil, helden = {}, strahlen = {}, regen = {}, kanonen = {}, kamera = false, offenAb = 0, halb = 9.5, blick = 4.9, fern = 0, fertig = false, verbindung = nil,
		ton = W.AKZENT, gruppe = o.modus == "zm", fans = {}, pegel = {}, lauf = {}, laufNr = -1, kranz = nil, kranzStrahlen = {}, grund = nil, streifen = {}, fontaenen = {}, raketen = {}, raketeNr = 0, welle = nil,
		krone = nil, kroneHoch = 2, turm = 0, kroneDa = false, funkeln = nil, knallAb = 0, sieger = S.AB[1], hell = 0, blitz = nil, karte = nil, karteAuf = nil, ruhig = ruhig }
	lauf = b
	menue(false)
	GuiService.SelectedObject = nil
	o.zu(S.DUNKEL)
	b.verbindung = UIS.InputBegan:Connect(function(ein: InputObject)
		if TASTEN[ein.KeyCode] and not UIS:GetFocusedTextBox() then S.weiter() end
	end)
	task.spawn(function()
		local function bis(sek: number): boolean
			while lauf == b and not b.fertig and os.clock() - b.seit < sek do task.wait() end
			return lauf == b and not b.fertig
		end
		local ok, f = pcall(aufbauen, b)
		if lauf ~= b then return end
		if not ok then
			-- Geht beim Bauen etwas schief, soll wenigstens die Rangliste kommen
			warn("[Blechduell] Siegerehrung:", f)
			o.auf(0.3)
			schluss(b)
			return
		end
		if not bis(S.DUNKEL) then return end
		b.kamera = true
		-- Skins anziehen: einem je Bild, zuerst dem, der zuerst auffährt
		for i = #b.helden, 1, -1 do
			task.wait()
			if lauf ~= b then return end
			SkinLeben.eilt(b.helden[i].figur)
		end
		if not bis(S.AUF) then return end
		b.offenAb = os.clock()
		if b.bild then einblenden(b.bild) end
		o.auf(0.45)
		if bis(S.SEK) then schluss(b) end
	end)
	return true
end

-- ---------- Jedes Bild ----------
local function ton(b: Lauf, name: string, tempo: number, laut: number)
	if b.o.ton then b.o.ton(name, tempo, laut) end
end
local function salve(b: Lauf, n: number)
	for _, e in b.kanonen do e:Emit(menge(n)) end
	ton(b, "kiste", 1.5, 0.3)
end

-- Der große Augenblick: Alle Lichter an, Konfetti, Druckwelle, Fontänen, die Krone fällt
local function knall(b: Lauf, t: number)
	b.knallAb = t
	salve(b, 18)
	for _, e in b.regen do
		e.Rate = menge(12)
		e.Enabled = true
	end
	if b.welle then b.welle:Emit(1) end
	local z = b.blitz
	if z and not b.ruhig then
		z.BackgroundTransparency = 0.5
		W.tween(z, 0.4, { BackgroundTransparency = 1 })
	end
	ton(b, "selten4", 1, 0.5)
end

-- Auftritt: Scheinwerfer an, Leuchttafel an; beim Sieger kommt der Knall
local function auftritt(b: Lauf, h: Held, i: number, t: number)
	h.da = true
	if h.licht then h.licht.Enabled = true end
	h.schild.Enabled = true
	for _, l in h.schild:GetChildren() do W.plopp(l, 0.3, 0.6) end
	if i <= 3 then ton(b, "medaille", 1.25 - i * 0.12, 0.45) end
	local r = Regung.von(h.figur)
	if r then r.stauchV -= 3.2 end -- federt beim Anhalten in die Knie
	if i == 1 and not b.gruppe or b.gruppe and i == #b.helden then knall(b, t) end
end

local function bewegen(b: Lauf, h: Held, i: number, seit: number, t: number)
	-- Hebebühne
	local y = 0
	if not h.oben then
		local k = (seit - h.hubAb) / h.hubSek
		if k > 0 and h.y == -h.tief then
			ton(b, "rk_bau", 1.5 - i * 0.1, 0.22)
			if h.dampf then h.dampf:Emit(menge(14)) end
		end
		y = -h.tief * (1 - schwung(k))
		h.oben = k >= 1
		for _, s in h.block do s.teil.CFrame = s.cf + V(0, y, 0) end
	end
	local z = h.zuege[h.nr]
	if h.da and z and seit - h.ab >= z.ab then
		h.nr += 1
		Regung.geste(h.figur, z.geste)
		if z.sprung then h.sprungAb = t + 0.1 end
		if i == 1 and h.nr == 3 then salve(b, 10) end -- zu seiner eigenen Geste knallt es noch einmal
	end
	-- Freudensprung: Die Figur ist verankert, darum sagt die Ehrung der Bewegung (Regung.luau) selbst, wann die Füße in der Luft sind
	local r = Regung.von(h.figur)
	if r and r.bodenAb ~= math.huge then r.bodenAb, r.inLuft = math.huge, false end
	local k = (t - h.sprungAb) / SPRUNG_SEK
	if k >= 0 and k < 1 then
		if not h.hoch and r then
			h.hoch = true
			r.inLuft, r.fall = true, 0
			r.stauchV += 1.2
		end
		y += 4 * SPRUNG_HOCH * k * (1 - k)
	elseif h.hoch then
		h.hoch = false
		if r then
			r.inLuft = false
			r.stauchV -= 2.6
		end
	end
	if y ~= h.y then
		h.y = y
		h.wurzel.CFrame = h.stand + V(0, y, 0)
	end
end

-- Alles, was in der Halle leuchtet und zappelt
local RAKETEN = { 0.3, 0.75, 1.2, 1.7, 2.2, 2.65, 3.05, 3.45 } -- Sekunden nach dem Knall
local function hallenleben(b: Lauf, seit: number, t: number, dt: number)
	local u = if b.knallAb > 0 then t - b.knallAb else -1
	local soll = if u >= 0 then 1 else 0.14
	if math.abs(soll - b.hell) > 0.004 then
		b.hell += (soll - b.hell) * (1 - math.exp(-dt * 9))
		for _, s in b.streifen do s.teil.Color = s.farbe:Lerp(SCHWARZ, 0.8 * (1 - b.hell)) end
		if b.grund then b.grund.Brightness = 0.7 * b.hell end
		for i, s in b.kranzStrahlen do s.Brightness = b.hell * (if i % 2 == 0 then 0.75 else 1.15) end
	end
	local kranz = b.kranz
	if kranz and u >= 0 and not b.ruhig then kranz.CFrame = CF(S.ORT + V(0, 8.4, 6.6)) * WINKEL(0, 0, t * 0.22) end
	for i, p in b.pegel do
		if Leistung.stufe < 3 and (i + b.laufNr) % 2 == 0 then continue end
		local a = math.abs(sin(t * 5.3 + p.saat)) * (0.55 + 0.45 * sin(t * 2.1 + p.saat * 2.7))
		local h = 0.7 + b.hell * (1.2 + 6.2 * a) + (if u >= 0 then 4 * math.exp(-u * 2.5) else 0)
		p.teil.Size = V(p.breit, h, 0.3)
		p.teil.CFrame = p.ort * CF(0, h / 2, 0)
	end
	local nr = math.floor(t * (if u >= 0 then 14 else 7))
	if nr ~= b.laufNr then
		b.laufNr = nr
		for i, p in b.lauf do
			local an = (i + nr) % 6
			p.Color = if an == 0 then b.ton:Lerp(WEISS, 0.5) elseif an == 5 then b.ton:Lerp(SCHWARZ, 0.35) else b.ton:Lerp(SCHWARZ, 0.8)
		end
	end
	for _, f in b.fans do
		local jubel = if u >= 0 then 0.34 + 0.4 * math.exp(-u * 0.9) else 0.12
		local o = f.ort
		f.kern.CFrame = CF(o.Position + V(0, math.abs(sin(t * (if u >= 0 then 6.6 else 3.6) + f.saat)) * jubel, 0)) * WINKEL(0, 0, sin(t * 2.6 + f.saat * 2) * 0.13) * o.Rotation
	end
	-- Lichtkegel: Vor dem Sieger suchen sie hastig, beim Knall treffen sie sich auf ihm, danach wandern sie ruhig
	local ruhe = if u < 0 then 0 else weich((u - 0.9) / 1.2)
	for _, s in b.strahlen do
		local hoch = s.fuss.Y > 5
		local ziel: Vector3
		if u < 0 then
			ziel = s.fuss + V(sin(t * 3.1 + s.saat) * 7, 0, cos(t * 2.3 + s.saat) * 3)
		else
			local sanft = s.fuss + V(sin(t * 0.9 + s.saat) * 4.5, 0, cos(t * 0.7 + s.saat) * 2)
			ziel = if hoch then sanft else V(0, 3.6, 0):Lerp(sanft, ruhe)
		end
		s.ende.Position += (ziel - s.ende.Position) * (1 - math.exp(-dt * 10))
	end
	if u < 0 then return end
	local an = u < 1.2 or u > 2.75 and u < 3.9
	for _, e in b.fontaenen do
		if e.Enabled ~= an then e.Rate, e.Enabled = menge(75), an end
	end
	local rak = RAKETEN[b.raketeNr + 1]
	if rak and u >= rak and #b.raketen > 0 then
		b.raketeNr += 1
		b.raketen[(b.raketeNr - 1) % #b.raketen + 1]:Emit(menge(42))
		ton(b, "knall", 1.9 + sin(b.raketeNr * 2.4) * 0.25, 0.12)
	end
	-- Krone: fällt, prallt einmal ab, dreht sich dann schwebend mit
	local kr, h = b.krone, b.helden[1]
	local k = u / S.KRONE
	if k >= 1 and not b.kroneDa then
		b.kroneDa = true
		local fu = b.funkeln
		if fu then
			fu:Emit(menge(16))
			fu.Rate, fu.Enabled = menge(5), true
			ton(b, "serie", 1.3, 0.4)
		end
	end
	if kr and h then
		local hoch = if k < 1 then 6.5 * (1 - k * k) else 0.55 * math.exp(-(u - S.KRONE) * 5) * math.abs(sin((u - S.KRONE) * 9)) + 0.05 * sin(t * 2.4)
		local r = Regung.von(h.figur)
		kr.CFrame = h.wurzel.CFrame * (if r then Regung.krone(r, b.kroneHoch + hoch) else CF(0, b.kroneHoch + hoch, 0)) * WINKEL(0, t * 0.8 + math.max(0, 1 - k) * 8, 0)
	end
	-- Bauchbinde nur während der Nahaufnahme
	local karte = b.karte
	if karte then
		local auf = u > 0.12 and seit < b.sieger + S.WEITER + 0.25
		if auf ~= b.karteAuf then
			b.karteAuf = auf
			if auf then
				karte.Visible = true
				W.tween(karte, 0.45, { Position = UDim2.fromScale(0.045, 0.86) }, Enum.EasingStyle.Quint)
			elseif karte.Visible then
				W.tween(karte, 0.35, { Position = UDim2.fromScale(-0.6, 0.86) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			end
		end
	end
end

-- Drei Einstellungen: aus dem Publikum heraus, ganz nah vor dem Sieger, dann das Gesamtbild. Dazwischen gleitet die Kamera.
local function blickfeld(halb: number, weit: number, seite: number, mindest: number): number
	-- schmale Bildschirme (Tablet, Handy hochkant): so weit öffnen, dass alle ins Bild passen
	return math.clamp(math.deg(2 * math.atan(halb / weit / seite)), mindest, 115)
end
local function einstellung(b: Lauf, seit: number, seite: number): (Vector3, Vector3, number)
	local k = weich(seit / (S.SEK - S.AUF + 0.3))
	local w = -0.36 + 0.44 * k
	local r = 15 - 0.8 * k + b.fern
	local ort, ziel, feld = V(sin(w) * r, 5 + 0.9 * k, -cos(w) * r), V(0, b.blick, 0), blickfeld(b.halb, r - 0.7, seite, 50)
	if not b.gruppe then
		local h = STUFEN[1].h
		local m = weich((seit - b.sieger - S.WEITER) / 0.8)
		if m < 1 then
			local c = (seit - b.sieger) / 2.6
			local w2, r2 = 0.46 - 0.62 * c, 7.5 - 0.8 * c + b.turm * 0.9
			ort, ziel, feld = V(sin(w2) * r2, h + 1.35 + 0.7 * c, -cos(w2) * r2):Lerp(ort, m), V(0, h + 3.35 + b.turm * 0.45, 0):Lerp(ziel, m), blickfeld(3.6, 6.8, seite, 52) * (1 - m) + feld * m
		end
	end
	local a = weich((seit - b.sieger - (if b.gruppe then -0.1 else S.NAH)) / (if b.gruppe then 1 else 0.55))
	if a < 1 then
		local c = seit / 1.5
		ort, ziel, feld = V(4.8 - 1.7 * c, 3.15 + 0.3 * c, -12.9 + b.fern * -1 + 0.9 * c):Lerp(ort, a), V(0.3, 3.5 + 0.9 * c, 0):Lerp(ziel, a), blickfeld(b.halb * 0.94, 12.2, seite, 52) * (1 - a) + feld * a
	end
	return ort, ziel, feld
end

-- Kamera, Hebebühnen, Sprünge und Lichter. true = die Kamera gehört gerade der Ehrung
function S.bild(cam: Camera, dt: number): boolean
	local b = lauf
	if not b or not b.kamera then return false end
	local t = os.clock()
	local seit = if b.offenAb > 0 then t - b.offenAb else 0
	if b.offenAb > 0 then
		for i, h in b.helden do
			if not h.da and seit >= h.ab then auftritt(b, h, i, t) end
			bewegen(b, h, i, seit, t)
		end
	end
	hallenleben(b, seit, t, math.min(dt, 0.1))
	local vp = cam.ViewportSize
	local seite = if vp and vp.Y > 1 then vp.X / vp.Y else 1.78
	local ort, ziel, feld = einstellung(b, seit, seite)
	if b.knallAb > 0 and not b.ruhig then
		local s = math.exp(-(t - b.knallAb) * 6.5)
		if s > 0.01 then
			ziel += V(sin(t * 61) * 0.2, sin(t * 53) * 0.16, 0) * s
			feld -= 7 * s
		end
	end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = math.clamp(feld, 20, 115)
	cam.CFrame = CFrame.lookAt(S.ORT + ort, S.ORT + ziel)
	return true
end

return S
