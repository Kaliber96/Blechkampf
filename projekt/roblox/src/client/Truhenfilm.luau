--!strict
-- Öffnungsfilm der Truhen: Die Truhe fällt in eine kleine Kammer, ruckt, ihr Schloss springt ab, der Deckel fliegt auf und federt nach, Licht und Münzen brechen
-- heraus, der beste Fund steigt sich drehend auf und fliegt ins Inventar, die Truhe zerfällt in Splitter. Danach zeigt Kiste.luau die Karten aller Gewinne.
-- Alles steht nur auf dem eigenen Rechner in einer geschlossenen Kammer weit weg von Karte und Lobby und wird ganz abgeräumt. Am Licht des Spiels
-- (Lighting) dreht niemand. Der Server hat längst entschieden, was drin ist: Hier wird nur gezeigt, nie gewürfelt.
-- Zeiten, Farben, Mengen, Kamera und Töne stehen in shared/Truhen.luau, die Form der Truhe in shared/Truhenbau.luau.
-- Ablauf: Kiste.luau ruft TF.spielen (wartet bis zum Ende), Main.client.luau ruft jedes Bild TF.bild. Alle Bewegungen folgen allein aus der Filmzeit b.t –
-- darum sehen sie bei 20 wie bei 120 Bildern je Sekunde gleich aus, und Beschleunigen ist nur ein größerer Schritt.
local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local HutBau = require(RS.Shared.HutBau)
local SkinBild = require(RS.Shared.SkinBild)
local Truhen = require(RS.Shared.Truhen)
local Truhenbau = require(RS.Shared.Truhenbau)
local Zier = require(RS.Shared.Zier)
local W = require(script.Parent.Werk)
local Glas = require(script.Parent.Glas)
local Leistung = require(script.Parent.Leistung)
local Regung = require(script.Parent.Regung)
local SkinLeben = require(script.Parent.SkinLeben)
local Ton = require(script.Parent.Ton)

local TF = {}
local PI = math.pi
local sin, cos, exp, clamp = math.sin, math.cos, math.exp, math.clamp
local rgb, V, CF, WINKEL = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local NEON, GLATT, METALL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal
local WALZE = Enum.PartType.Cylinder
local LIEGT = WINKEL(0, 0, PI / 2) -- Walze mit senkrechter Achse
local ACHSE_Z = WINKEL(0, PI / 2, 0) -- Walze mit Achse nach vorn
local GLITZER, RAUCH = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"
local WELLE, BLATT = "rbxasset://textures/particles/explosion01_shockwave_main.dds", "rbxasset://textures/particles/SquareParticle.png"
local MUND = V(0, 2.25, 0) -- Öffnung der Truhe

-- kiste: Art der Kiste; rang: 0 = kein Teil dabei, 1 gewöhnlich … 5 legendär, 6 mythisch; farbeVon: Farbe eines Ranges; teil: { t, i } des besten Fundes;
-- wert: "gem", "c" oder "tok", wenn kein Teil dabei ist; oben, unten, marke: Schrift zum Fund; film: Fläche für Schrift und Blitz; titel: Name der Kiste
export type Wahl = {
	kiste: string, rang: number, farbeVon: (number) -> Color3, teil: { t: string, i: number }?, wert: string, wertFarbe: Color3, film: Frame, titel: any, profil: any, tempo: number,
	oben: string?, unten: string, marke: string?, markeFarbe: Color3, markeSchrift: Color3,
}
type Phase = { name: string, ab: number, sek: number }
type Muenze = { teil: Part, ort: Vector3, v: Vector3, w: Vector3, dreh: number, still: boolean, prall: number, legt: number, lage: CFrame, achse: Vector3, winkel: number }
type Splitter = { teil: Part, ab: number, ort: Vector3, v: Vector3, g: Vector3, cf: CFrame, w: Vector3 }
type Lauf = {
	o: Wahl, st: Truhen.Stufe, stufe: number, t: number, ende: number, tempo: number, halt: number, fertig: boolean, ruhig: boolean, phasen: { Phase }, ab: { [string]: number }, sek: { [string]: number },
	plan: { { zeit: number, tu: () -> () } }, planNr: number, ordner: Folder?, anker: { [string]: Part }, truhe: Truhenbau.Truhe?, spruehen: { [string]: ParticleEmitter }, strahlen: { any }, saeulen: { any },
	lampe: PointLight?, muenzen: { Muenze }, muenzLos: boolean, klirr: number, klirrAb: number, farbe: Color3, stufenNr: number, glut: number, glutAlt: number, farbeAlt: Color3?, halo: BasePart?,
	fund: any, fundOrt: Vector3?, ring: { Part }, blitz: Frame?, schau: Frame?, beutel: any, beben: number, zerfall: { { s: Truhenbau.Stueck, ab: number, g: Vector3, cf: CFrame, w: Vector3, gross: boolean, sagt: boolean } }?, splitter: { Splitter }, splitterZahl: number, anfang: number, farbAb: number, merk: any, kameraAn: boolean, letzte: CFrame?, letzteLage: string, gebaut: boolean,
}
local lauf: Lauf? = nil
TF.messung = { teile = 0, strahlen = 0, lichter = 0, muenzen = 0, sekunden = 0, bilder = 0 } -- für die Prüfung

-- ---------- Bausteine ----------
local function teil(eltern: Instance, name: string, g: Vector3, cf: CFrame, farbe: Color3, mat: Enum.Material, form: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if form then p.Shape = form end
	p.Size, p.Color, p.Material = g, farbe, mat
	p.CFrame = CF(Truhen.ORT) * cf
	p.Parent = eltern
	return p
end
local function anker(b: Lauf, name: string, g: Vector3, cf: CFrame): Part
	local p = teil(b.ordner :: Folder, name, g, cf, SCHWARZ, GLATT)
	p.Transparency = 1
	b.anker[name] = p
	return p
end
local function punkt(p: BasePart, ort: Vector3): Attachment
	local a = Instance.new("Attachment")
	a.Position = ort
	a.Parent = p
	return a
end
local function kurve(...: number): NumberSequence
	local a, k = { ... }, {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
local function weich(k: number): number
	k = clamp(k, 0, 1)
	return k * k * k * (k * (k * 6 - 15) + 10)
end
local function aus(k: number): number -- schnell los, weich aus
	k = 1 - clamp(k, 0, 1)
	return 1 - k * k * k
end
-- Der Deckel hängt an einer Feder: fährt weich an, schießt über und schwingt nach. k = Sekunden seit dem Loslassen
local function feder(k: number, tempo: number, federn: number): number
	if k <= 0 then return 0 end
	local d = math.sqrt(math.max(0.0001, 1 - federn * federn))
	return 1 - exp(-federn * tempo * k) * (cos(d * tempo * k) + federn / d * sin(d * tempo * k))
end
TF.feder = feder -- für die Prüfung

local function klang(b: Lauf, name: string, hoeher: number?, leiser: number?)
	local l = b.st.toene[name]
	if not l then return end
	W.gespielt["truhe_" .. name] = (W.gespielt["truhe_" .. name] or 0) + 1
	for _, k in l do
		local function los()
			if lauf == b and W.ton then W.ton(k.ton, k.tempo * (hoeher or 1), k.laut * (leiser or 1)) end
		end
		if k.nach and k.nach > 0 then task.delay(k.nach / b.tempo, los) else los() end
	end
end
local function spruehen(b: Lauf, name: string, mal: number?)
	local e = b.spruehen[name]
	local n = b.st.teilchen[name]
	if e and n and n[b.stufe] > 0 then e:Emit(math.max(1, math.floor(n[b.stufe] * (mal or 1) + 0.5))) end
end
local function emitter(b: Lauf, name: string, eltern: Instance, bild: string, farbe: Color3, eig: { [string]: any }): ParticleEmitter
	local e: any = Instance.new("ParticleEmitter")
	e.Name, e.Enabled, e.Texture, e.Color, e.Rate = "Truhe_" .. name, false, bild, ColorSequence.new(farbe), 0
	e.LightEmission, e.LightInfluence = 1, 0
	for k, v in eig do e[k] = v end
	e.Parent = eltern
	b.spruehen[name] = e
	return e
end

-- ---------- Die Kammer ----------
-- Rundum geschlossen: So sieht sie bei Tag- und Nachtkarten gleich aus, ohne dass jemand das Licht des Spiels anfasst
local WAND_R, WAND_H, BODEN = 17, 17, -0.6
local function kammer(b: Lauf)
	local f, st, stufe = b.ordner :: Folder, b.st, b.stufe
	local L, T = st.farben.licht, st.farben.tief
	local wand, boden = st.farben.wand, st.farben.boden
	teil(f, "Boden", V(1, 2 * WAND_R + 3, 2 * WAND_R + 3), CF(0, BODEN - 0.5, 0) * LIEGT, boden, GLATT, WALZE).Reflectance = 0.05
	teil(f, "Decke", V(1, 2 * WAND_R + 3, 2 * WAND_R + 3), CF(0, WAND_H, 0) * LIEGT, wand:Lerp(SCHWARZ, 0.5), GLATT, WALZE).CastShadow = true
	for i = 0, 7 do teil(f, "Wand", V(14.4, WAND_H + 1, 1), WINKEL(0, i * PI / 4, 0) * CF(0, WAND_H / 2 - 0.5, WAND_R + 0.5), wand, GLATT).CastShadow = true end
	-- Podest: zwei Stufen, dazwischen ein Lichtring
	teil(f, "Stufe", V(0.3, 13, 13), CF(0, BODEN + 0.15, 0) * LIEGT, boden:Lerp(WEISS, 0.07), GLATT, WALZE)
	teil(f, "Ring", V(0.12, 9.9, 9.9), CF(0, -0.22, 0) * LIEGT, L, NEON, WALZE)
	teil(f, "Podest", V(0.3, 9.6, 9.6), CF(0, -0.15, 0) * LIEGT, boden:Lerp(WEISS, 0.14), METALL, WALZE)
	if stufe >= 2 then
		teil(f, "Einlage", V(0.02, 8.7, 8.7), CF(0, 0, 0) * LIEGT, T, NEON, WALZE)
		teil(f, "Platte", V(0.04, 8.5, 8.5), CF(0, 0, 0) * LIEGT, boden:Lerp(SCHWARZ, 0.2), GLATT, WALZE)
	end
	-- Lichtkranz an der Rückwand: nimmt im Film die Farbe der Seltenheit an
	local halo = teil(f, "Kranz", V(0.3, 13.6, 13.6), CF(0, 5.6, -14.4) * ACHSE_Z, T, NEON, WALZE)
	b.halo = halo
	teil(f, "Kranzscheibe", V(0.36, 12.9, 12.9), CF(0, 5.6, -14.3) * ACHSE_Z, wand:Lerp(SCHWARZ, 0.25), GLATT, WALZE)
	-- Säulen mit Lichtstreifen
	for i, w in if stufe >= 2 then { -0.62, 0.62, -1.08, 1.08 } else { -0.62, 0.62 } do
		local c = WINKEL(0, PI - w, 0) * CF(0, 0, 13.4)
		teil(f, "Saeule", V(WAND_H, 2.1, 2.1), c * CF(0, WAND_H / 2 + BODEN, 0) * LIEGT, wand:Lerp(WEISS, 0.1), METALL, WALZE)
		teil(f, "Streifen", V(0.22, WAND_H, 0.2), c * CF(0, WAND_H / 2 + BODEN, -1.02), if i <= 2 then L else T, NEON)
	end
	if stufe >= 3 then
		Truhenbau.kristalle(b.st.modell, f, {
			{ ort = CF(Truhen.ORT + V(-7.6, BODEN - 0.1, -8.6)) * WINKEL(0, 0.3, 0.22), hoch = 3.4, dick = 0.62 },
			{ ort = CF(Truhen.ORT + V(7.9, BODEN - 0.1, -8.2)) * WINKEL(0, 0.7, -0.26), hoch = 2.9, dick = 0.55 },
		}, 1)
	end

	-- Licht: Nachtkarten hellt die Belichtung des Servers auf, dann leuchten die Lampen entsprechend schwächer
	local mal = 1 / 2 ^ (tonumber(Lighting.ExposureCompensation) or 0)
	local vorn = anker(b, "Vorn", V(1, 1, 1), CFrame.lookAt(Truhen.ORT + V(3.5, 10, 9), Truhen.ORT + V(0, 1.6, 0)) - Truhen.ORT)
	local spot = Instance.new("SpotLight")
	spot.Face, spot.Angle, spot.Range = Enum.NormalId.Front, 62, 30
	spot.Brightness, spot.Color, spot.Shadows = st.licht.grund * 2.2 * mal, rgb(255, 240, 226), st.licht.schatten[stufe] == true
	spot.Parent = vorn
	local glut = anker(b, "Glut", V(0.4, 0.4, 0.4), CF(0, 2.4, 2.6))
	local lampe = Instance.new("PointLight")
	lampe.Range, lampe.Brightness, lampe.Color, lampe.Shadows = 15, st.licht.truhe * mal, L, false
	lampe.Parent = glut
	b.lampe = lampe
	if stufe >= 2 then
		local h = anker(b, "Hinten", V(1, 1, 1), CF(0, 7, -9.5))
		local p = Instance.new("PointLight")
		p.Range, p.Brightness, p.Color, p.Shadows = 20, st.licht.grund * 0.9 * mal, L, false
		p.Parent = h
	end

	-- Lichtstrahlen aus der Truhe: ein Fächer und zwei Säulen; bis zum Lichtstoß unsichtbar
	local mund = anker(b, "Mund", V(3.2, 0.2, 2), CF(MUND))
	local function strahl(name: string, ende: Vector3, w0: number, w1: number, durch: number, farbe: Color3): (any, Attachment)
		local a0, a1 = punkt(mund, V(ende.X * 0.12, -0.5, ende.Z * 0.12)), punkt(mund, ende)
		local s = W.neu("Beam", { Name = name, Attachment0 = a0, Attachment1 = a1, Width0 = w0, Width1 = w1, FaceCamera = true, Segments = 2, Color = ColorSequence.new(farbe:Lerp(WEISS, 0.35), farbe),
			Transparency = kurve(0, durch, 0.45, durch + (1 - durch) * 0.4, 1, 1), LightEmission = 1, LightInfluence = 0, Brightness = 0 }, mund)
		return s, a1
	end
	local n = st.strahlen[stufe]
	for i = 1, n do
		local w = (i - (n + 1) / 2) / n * 2.5
		local s, a = strahl("Strahl", V(sin(w) * 9, cos(w) * 9, 0), 0.35, if i % 2 == 0 then 1.5 else 2.5, 0.42, L)
		table.insert(b.strahlen, { beam = s, ende = a, w = w, lang = if i % 2 == 0 then 11 else 8.6, saat = i * 1.7 })
	end
	local s1 = strahl("Saeule", V(0, 13, 0), 2.6, 4.6, 0.35, L)
	local s2 = strahl("Saeule", V(0, 13, 0), 1.2, 2, 0.3, WEISS)
	b.saeulen = { s1, s2 }

	-- Teilchen
	emitter(b, "staub", anker(b, "Fuss", V(4.6, 0.1, 3.4), CF(0, 0.1, 0)), RAUCH, boden:Lerp(rgb(190, 170, 230), 0.6), { Size = kurve(0, 0.7, 1, 2.6), Transparency = kurve(0, 0.55, 0.5, 0.8, 1, 1), Lifetime = NumberRange.new(0.5, 0.9),
		Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(85, 85), Drag = 3, LightEmission = 0.2, LightInfluence = 0.6, Rotation = NumberRange.new(0, 360) })
	emitter(b, "ruckfunken", anker(b, "Fuge", V(3.9, 0.1, 0.2), CF(0, 2.2, 1.5) * WINKEL(PI / 2, 0, 0)), GLITZER, st.farben.hell, { Size = kurve(0, 0.34, 1, 0), Transparency = kurve(0, 0, 0.7, 0.2, 1, 1), Lifetime = NumberRange.new(0.3, 0.6),
		Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(50, 50), Acceleration = V(0, -9, 0) })
	emitter(b, "schlossfunken", anker(b, "Schloss", V(0.6, 0.1, 0.6), CF(0, 1.7, 1.7) * WINKEL(PI / 2, 0, 0)), GLITZER, st.farben.schlossfunken, { Size = kurve(0, 0.42, 1, 0), Transparency = kurve(0, 0, 0.7, 0.1, 1, 1), Lifetime = NumberRange.new(0.35, 0.7),
		Speed = NumberRange.new(5, 12), SpreadAngle = Vector2.new(70, 70), Acceleration = V(0, -24, 0) })
	emitter(b, "stoss", mund, GLITZER, L, { Size = kurve(0, 0.75, 0.5, 0.5, 1, 0), Transparency = kurve(0, 0, 0.7, 0.15, 1, 1), Lifetime = NumberRange.new(0.7, 1.3), Speed = NumberRange.new(9, 20), SpreadAngle = Vector2.new(42, 42),
		Acceleration = V(0, -13, 0), Drag = 1.1, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-160, 160) })
	emitter(b, "glitzer", anker(b, "Oben", V(7, 0.1, 3), CF(0, 8.4, 0)), GLITZER, st.farben.hell, { EmissionDirection = Enum.NormalId.Bottom, Size = kurve(0, 0, 0.25, 0.3, 1, 0), Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(30, 30), Acceleration = V(0, -1.4, 0), RotSpeed = NumberRange.new(-120, 120) })
	local wo = anker(b, "Fund", V(0.4, 0.4, 0.4), CF(0, st.gewinn.hoch, 0))
	emitter(b, "glanz", wo, GLITZER, WEISS, { Size = kurve(0, 0, 0.3, 0.5, 1, 0), Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(2, 5), SpreadAngle = Vector2.new(180, 180), Drag = 2, RotSpeed = NumberRange.new(-120, 120) })
	emitter(b, "splitter", anker(b, "Truhe", V(4, 2.6, 2.6), CF(0, 1.7, 0)), BLATT, L, { Size = kurve(0, 0.3, 1, 0), Transparency = kurve(0, 0, 0.7, 0.2, 1, 1), Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(60, 60), Acceleration = V(0, 4, 0), Drag = 1.5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-260, 260) })
	emitter(b, "welle", punkt(mund, V(0, -1.9, 0)), WELLE, L, { Size = kurve(0, 2, 1, 17), Transparency = kurve(0, 0.2, 0.6, 0.55, 1, 1), Lifetime = NumberRange.new(0.6), Speed = NumberRange.new(0.02), Orientation = Enum.ParticleOrientation.VelocityPerpendicular })
	local treiben = emitter(b, "treiben", anker(b, "Luft", V(13, 5, 7), CF(0, 2.6, -1)), GLITZER, st.farben.hell, { Size = kurve(0, 0, 0.3, 0.17, 0.8, 0.14, 1, 0), Lifetime = NumberRange.new(1.8, 2.8), Speed = NumberRange.new(0.2, 0.8), SpreadAngle = Vector2.new(180, 180) })
	treiben.Rate, treiben.Enabled = st.treiben[stufe], true
	if st.nebel[stufe] > 0 then
		local nebel = emitter(b, "nebel", anker(b, "Nebel", V(20, 0.2, 14), CF(0, -0.3, -2)), RAUCH, L:Lerp(rgb(120, 120, 170), 0.5), { Size = kurve(0, 3, 1, 6.5), Transparency = kurve(0, 1, 0.3, 0.88, 0.7, 0.9, 1, 1), Lifetime = NumberRange.new(3, 4.5),
			Speed = NumberRange.new(0.2, 0.7), SpreadAngle = Vector2.new(80, 80), LightEmission = 0.3, LightInfluence = 0.5, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-12, 12) })
		nebel.Rate, nebel.Enabled = st.nebel[stufe], true
	end
	-- Münzen warten unsichtbar in der Truhe
	local mz = st.muenzen
	for i = 1, mz.zahl[stufe] do
		local w, u = i * 2.4, (i * 0.618) % 1
		local weit = mz.weit[1] + (mz.weit[2] - mz.weit[1]) * ((i * 0.377) % 1)
		local p = teil(f, "Muenze", V(0.1, 0.58, 0.58), CF(MUND - V(0, 1, 0)), st.gold[i % #st.gold + 1], METALL, WALZE)
		p.Transparency = 1
		table.insert(b.muenzen, { teil = p, ort = V(cos(w) * 0.9, 2, sin(w) * 0.5), v = V(cos(w) * weit, mz.hoch[1] + (mz.hoch[2] - mz.hoch[1]) * u, math.abs(sin(w)) * weit * 0.75 - 0.6), w = V(sin(w), 0.4, cos(w)).Unit, dreh = 7 + u * 9, still = false, prall = 0, legt = 0, lage = CF(), achse = V(1, 0, 0), winkel = 0 })
	end
end

-- ---------- Der beste Fund ----------
-- Starres Abbild eines Roboters: nur seine sichtbaren Teile, ohne Gelenke, Funken und Leben
local function abbild(m: Model, wurzel: BasePart, eltern: Instance): Model
	local neu = Instance.new("Model")
	neu.Name = "Fund"
	for _, x in m:GetDescendants() do
		if not x:IsA("BasePart") or (x.Transparency >= 0.99 and x ~= wurzel) then continue end
		local p = x:Clone() :: BasePart
		for _, k in p:GetChildren() do
			if not k:IsA("DataModelMesh") and not k:IsA("Decal") then k:Destroy() end
		end
		p.Anchored = true
		p.CFrame = x.CFrame
		p.Parent = neu
		if x == wurzel then neu.PrimaryPart = p end
	end
	neu.Parent = eltern
	return neu
end
-- Gibt zurück: stell(Ort der Mitte, Drehung um die Hochachse), weg() und die Figur (nur bei Robotern)
local function fundBauen(b: Lauf): any
	local o = b.o
	local f = b.ordner :: Folder
	local t = o.teil
	local unten = Truhen.ORT - V(0, 9, 0)
	if t and (t.t == "s" or t.t == "a") then
		-- Ein echter Roboter wie auf dem Siegertreppchen: Skin und Aura ziehen SkinLeben und AuraLeben an, die Gesten macht Regung
		local p = o.profil or {}
		local skin = if t.t == "s" then t.i else tonumber(p.skin) or 0
		local farbe, arm = SkinBild.farben(skin)
		local mass = b.st.gewinn.roboter
		local m = Bau.roboter({ name = "Truhenfund", farbe = farbe or W.AKZENT, arm = arm, akzent = rgb(61, 252, 255), hut = if t.t == "s" then 0 else tonumber(p.hut) or 0, skin = skin, aura = if t.t == "a" then t.i else nil, mass = mass, schlicht = b.stufe <= 1 })
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then hum:Destroy() end
		for _, x in m:GetDescendants() do
			if x:IsA("BasePart") then x.CanCollide, x.CanQuery, x.CanTouch = false, false, false end
		end
		local wurzel = m.PrimaryPart :: BasePart
		wurzel.Anchored = true
		m:PivotTo(CF(unten))
		m.Parent = workspace
		SkinLeben.eilt(m)
		local bild: Model? = nil
		local r: any
		r = { figur = m, stell = function(ort: Vector3, w: number, mass: number)
			local g = if bild then nil else Regung.von(m)
			if g and g.bodenAb ~= math.huge then g.bodenAb, g.inLuft, g.boden = math.huge, false, nil end -- er schwebt: weder springen noch mit Staub landen
			if mass < 1 and not bild then
				-- Abflug: Der lebende Roboter (Gelenke, Skin, Aura bewegen sich selbst) lässt sich nicht verkleinern. Ein starres Abbild seiner Teile fliegt weiter
				bild = abbild(m, wurzel, f)
				r.figur = nil
				m:Destroy()
			end
			local x = bild or m
			if bild then bild:ScaleTo(mass) end
			x:PivotTo(CF(Truhen.ORT + ort - V(0, 0.15 * mass, 0)) * WINKEL(0, w + PI, 0))
		end, weg = function()
			m:Destroy()
			if bild then bild:Destroy() end
		end }
		return r
	end
	local m = Instance.new("Model")
	m.Name = "Fund"
	local kern = teil(m, "Kern", V(0.3, 0.3, 0.3), CF(0, -9, 0), SCHWARZ, GLATT)
	kern.Transparency = 1
	m.PrimaryPart = kern
	local hut = if t and t.t == "h" then HutBau.bauen(kern, WINKEL(0, PI, 0), t.i, rgb(61, 252, 255), 2.1) else nil
	local hoch = 0
	if t and hut then
		hut.Parent = m
		local oben, tief = HutBau.masse(t.i)
		hoch = -(oben + tief) / 2 * 2.1
	elseif t then
		-- Schussfarbe: ein großes Geschoss zieht seinen Schweif auf einer schrägen Bahn, eine Runde in anderthalb Sekunden
		local z: any = Zier.stueck("s", t.i)
		local farben: { Color3 } = if z then z.f else { o.farbeVon(b.o.rang) }
		local n = ({ 13, 17, 20 })[b.stufe]
		local kugeln: { { teil: Part, w: number } } = {}
		local dunkel = z ~= nil and z.art == "dunkel" and farben[2] ~= nil
		for k = 0, n do
			local u = k / n
			local d = if k == 0 then 1 else 0.86 * (1 - u) ^ 1.1 + 0.1
			local stelle = u * (#farben - 1)
			local i = math.min(#farben, math.floor(stelle) + 1)
			local c = farben[i]:Lerp(farben[math.min(#farben, i + 1)], stelle - math.floor(stelle))
			if k == 0 and not dunkel then c = farben[1]:Lerp(WEISS, 0.6) elseif k > 0 then c = c:Lerp(b.st.farben.wand, u * u * 0.6) end
			local p = teil(m, if k == 0 then "Geschoss" else "Schweif", V(d, d, d), CF(0, -9, 0), c, NEON, Enum.PartType.Ball)
			if k > 0 then p.Transparency = 0.12 + 0.72 * u end
			table.insert(kugeln, { teil = p, w = u * 3.3 })
		end
		local schein = teil(m, "Schein", V(1.6, 1.6, 1.6), CF(0, -9, 0), farben[1], NEON, Enum.PartType.Ball)
		schein.Transparency = 0.72
		table.insert(kugeln, { teil = schein, w = 0 })
		m.Parent = f
		-- die Bahn kippt zur Kamera und zur Seite: So sieht man sie als offene Schleife statt als Strich
		local bahn = WINKEL(0.72, 0, 0.3)
		return { figur = nil, stell = function(ort: Vector3, _: number, mass: number, seit: number)
			if m:GetScale() ~= mass then m:ScaleTo(mass) end
			local c = CF(Truhen.ORT + ort) * bahn
			local w = seit * 2 * PI / 1.5
			for _, x in kugeln do x.teil.CFrame = c * CF(cos(w - x.w) * 1.45 * mass, 0, -sin(w - x.w) * 1.45 * mass) end
		end, weg = function() m:Destroy() end }
	elseif o.wert == "gem" then
		-- großer geschliffener Stein: zwei achtflächige Spitzen und ein Gürtel
		local c = o.wertFarbe
		local toene = { c:Lerp(WEISS, 0.6), c, c:Lerp(SCHWARZ, 0.35), c:Lerp(WEISS, 0.2) }
		for _, s in { 1, -1 } do
			for k = 0, 1 do
				local h = if s > 0 then 0.75 else 1.35
				for i = 0, 3 do
					teil(m, "Schliff", V(0.92, h, 0.92), CF(0, -9 + s * 0.05, 0) * WINKEL(if s > 0 then 0 else PI, i * PI / 2 + k * PI / 4, 0) * CF(-0.46, h / 2, 0.46), toene[(i + k * 2 + (if s > 0 then 0 else 1)) % 4 + 1], NEON, Enum.PartType.CornerWedge)
				end
			end
		end
	else
		-- große Blechmünze mit Zahnrad
		local g = W.GOLD
		local c = CF(0, -9, 0) * ACHSE_Z
		teil(m, "Rand", V(0.34, 2.5, 2.5), c, g, METALL, WALZE).Reflectance = 0.12
		teil(m, "Feld", V(0.38, 2.12, 2.12), c, g:Lerp(SCHWARZ, 0.28), METALL, WALZE)
		for k = 0, 3 do teil(m, "Zahn", V(1.62, 0.3, 0.44), CF(0, -9, 0) * WINKEL(0, 0, k * PI / 4), g:Lerp(WEISS, 0.3), METALL) end
		teil(m, "Rad", V(0.46, 1.2, 1.2), c, g:Lerp(WEISS, 0.3), METALL, WALZE)
		teil(m, "Loch", V(0.5, 0.5, 0.5), c, g:Lerp(SCHWARZ, 0.4), METALL, WALZE)
	end
	m.Parent = f
	return { figur = nil, stell = function(ort: Vector3, w: number, mass: number)
		if m:GetScale() ~= mass then m:ScaleTo(mass) end
		m:PivotTo(CF(Truhen.ORT + ort + V(0, hoch * mass, 0)) * WINKEL(0, w, 0))
	end, weg = function() m:Destroy() end }
end

-- Lichtring unter dem Fund: geht auf, wenn er über der Truhe schwebt, und weitet sich beim Abflug
local RING = 12
local function ringBauen(b: Lauf)
	if b.st.gewinn.ring <= 0 then return end
	for i = 1, RING do
		local p = teil(b.ordner :: Folder, "Lichtring", V(0.1, 0.05, 0.07), CF(0, -9, 0), b.farbe:Lerp(WEISS, 0.35), NEON)
		p.Transparency = 1
		b.ring[i] = p
	end
end
local function ringStellen(b: Lauf, ort: Vector3, k: number, u: number)
	if #b.ring == 0 then return end
	local auf = aus((k - 0.45) / 0.5)
	local weg = clamp(u / 0.3, 0, 1)
	local r = b.st.gewinn.ring * auf * (1 + 0.8 * weg)
	local lang = 2 * r * math.tan(PI / RING) + 0.02
	local fuss = if u > 0 then b.st.gewinn.hoch else ort.Y
	local c = CF(Truhen.ORT + V(0, fuss - 2.02, 0.2)) * WINKEL(0, b.t * 0.6, 0)
	for i, p in b.ring do
		p.Transparency = if k < 0.45 then 1 else weg
		p.Color = b.farbe:Lerp(WEISS, 0.6)
		p.Size = V(math.max(0.05, lang), 0.09, 0.15 * (1 - 0.6 * weg))
		p.CFrame = c * WINKEL(0, i * 2 * PI / RING, 0) * CF(0, 0, r)
	end
end

-- ---------- Schrift und Blitz ----------
local function blitzen(b: Lauf, farbe: Color3, stark: number, sek: number)
	if b.ruhig then return end
	local z = b.blitz
	if not z then return end
	z.BackgroundColor3 = farbe
	z.BackgroundTransparency = 1 - stark
	W.tween(z, sek, { BackgroundTransparency = 1 })
end
local function anschreiben(b: Lauf)
	local o = b.o
	local schau: Frame = W.neu("Frame", { Name = "Schau", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 43 }, o.film)
	b.schau = schau
	-- Dunkles Band hinter der Schrift: Dort steht die helle Front der Truhe. Zu den Seiten läuft es weich aus, oben und unten ein feiner Strich in der Farbe des Fundes
	local band: Frame = W.neu("Frame", { Name = "Band", BackgroundColor3 = W.BG:Lerp(SCHWARZ, 0.4), BackgroundTransparency = 0, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.715), Size = UDim2.fromScale(0.2, 0.215), ZIndex = 46 }, schau)
	W.neu("UIGradient", { Transparency = kurve(0, 1, 0.14, 0.1, 0.86, 0.1, 1, 1) }, band)
	for i = 0, 1 do
		local s = W.neu("Frame", { Name = "Strich", BackgroundColor3 = b.farbe, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.new(1, 0, 0, 2), ZIndex = 47 }, band)
		W.neu("UIGradient", { Transparency = kurve(0, 1, 0.3, 0, 0.7, 0, 1, 1) }, s)
	end
	W.tween(band, 0.3, { Size = UDim2.fromScale(0.86, 0.215) })
	if o.oben then
		local l = W.text(schau, o.oben, UDim2.fromScale(0.1, 0.735), UDim2.fromScale(0.8, 0.1), 42, b.farbe:Lerp(WEISS, 0.22), 48)
		l.Name = "Seltenheit"
		l.Font = W.TITEL
		l.TextStrokeTransparency = 0
		W.plopp(l, 0.35)
	end
	local n = W.text(schau, o.unten, UDim2.fromScale(0.1, 0.9), UDim2.fromScale(0.8, 0.07), 26, W.WEISS, 48)
	n.Name = "Name"
	n.TextTransparency, n.TextStrokeTransparency = 1, 1
	W.tween(n, 0.4, { TextTransparency = 0, TextStrokeTransparency = 0, Position = UDim2.fromScale(0.1, 0.84) })
	if o.marke then
		local breit = if #o.marke > 8 then 0.3 else 0.16
		local m = W.text(schau, o.marke, UDim2.fromScale(if #o.marke > 8 then 0.6 else 0.64, 0.2), UDim2.fromScale(breit, 0.1), 34, o.markeSchrift, 48)
		m.Name = "Neu"
		m.BackgroundTransparency = 0
		m.BackgroundColor3 = o.markeFarbe
		m.Rotation = 8
		W.rund(m, 10)
		W.plopp(m, 0.4, 2.6)
	end
end
-- Rundes Fach oben rechts: Dorthin fliegt der Fund
TF.FACH = { x = 0.9, y = 0.17 }
local function fachZeigen(b: Lauf)
	local f = W.neu("Frame", { Name = "Inventar", BackgroundColor3 = W.BG2, BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(TF.FACH.x, TF.FACH.y), Size = UDim2.fromScale(0.16, 0.16), ZIndex = 44 }, b.o.film)
	W.neu("UIAspectRatioConstraint", { AspectRatio = 1 }, f)
	W.kreis(f)
	W.strich(f, b.farbe, 3) -- zuerst nur ein Ring: Durch ihn sieht man den Fund ankommen
	W.plopp(f, 0.3)
	b.beutel = f
end
-- Der Fund ist da: Das Fach füllt sich in seiner Farbe, Funken springen heraus
local function fachFuellen(b: Lauf)
	local f = b.beutel
	if not f then return end
	f.BackgroundColor3 = b.farbe:Lerp(WEISS, 0.5)
	f.BackgroundTransparency = 0
	W.tween(f, 0.3, { BackgroundColor3 = b.farbe:Lerp(W.BG2, 0.72), BackgroundTransparency = 0.12 })
	W.wert(f, "paket", 45)
	W.plopp(f, 0.3, 1.35)
	local n = b.st.teilchen.ankunft[b.stufe]
	for i = 1, n do
		local w, weit = i * 2.4, 0.75 + 0.55 * ((i * 0.618) % 1)
		local g = 0.05 + 0.05 * ((i * 0.377) % 1)
		local p = W.neu("Frame", { Name = "Funke", BackgroundColor3 = if i % 3 == 0 then WEISS else b.farbe:Lerp(WEISS, 0.3), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 + 0.4 * cos(w), 0.5 + 0.4 * sin(w)), Size = UDim2.fromScale(g, g), Rotation = 45, ZIndex = 46 }, f)
		W.tween(p, 0.35 + 0.12 * weit, { Position = UDim2.fromScale(0.5 + weit * cos(w), 0.5 + weit * sin(w)), Size = UDim2.fromScale(0, 0), BackgroundTransparency = 0.3 })
	end
end

-- ---------- Ablauf ----------
local function faerben(b: Lauf, nr: number)
	local o = b.o
	b.stufenNr, b.farbAb = nr, os.clock()
	b.farbe = if o.rang == 0 and nr >= 5 then o.wertFarbe else o.farbeVon(clamp(math.min(nr, math.max(1, o.rang)), 1, 6))
	if nr >= 5 and o.rang > 5 then b.farbe = o.farbeVon(o.rang) end
	local f = b.farbe
	if b.lampe then b.lampe.Color = f end
	if b.halo then b.halo.Color = f:Lerp(SCHWARZ, if nr >= 5 then 0 else 0.35) end
	for _, s in b.strahlen do s.beam.Color = ColorSequence.new(f:Lerp(WEISS, 0.5), f) end
	if b.saeulen[1] then b.saeulen[1].Color = ColorSequence.new(f:Lerp(WEISS, 0.35), f) end
	for _, n in { "ruckfunken", "stoss", "glanz", "welle", "glitzer" } do
		local e = b.spruehen[n]
		if e then e.Color = ColorSequence.new(f:Lerp(WEISS, 0.45), f) end
	end
end
local function planen(b: Lauf)
	local ab, sek, st = b.ab, b.sek, b.st
	local function am(zeit: number, tu: () -> ()) table.insert(b.plan, { zeit = zeit, tu = tu }) end
	am(0, function() klang(b, "sturz") end)
	am(ab.ankunft + sek.ankunft * 0.62, function()
		klang(b, "aufsetzen")
		spruehen(b, "staub")
		b.beben = 0.6
	end)
	-- Im ruhigen Augenblick nach dem Aufsetzen wird der Fund gebaut: Ein kleiner Ruckler fiele hier nicht auf
	am(ab.spannung - 0.03, function()
		if b.fund then return end
		local ok, f = pcall(fundBauen, b)
		if ok then
			b.fund = f
			ringBauen(b)
		else warn("[Blechduell] Truhenfund: " .. tostring(f)) end
	end)
	-- Beschleunigt lägen die Farbwechsel zu dicht: Dann bleibt zwischen zweien mindestens eine halbe Sekunde (höchstens drei je Sekunde)
	local function ruhigFaerben(nr: number)
		if b.tempo <= 1 or os.clock() - b.farbAb >= 0.5 then faerben(b, nr) end
	end
	for i, r in st.rucke do
		am(ab.spannung + r.ab * sek.spannung, function()
			ruhigFaerben(i)
			klang(b, "ruck", 0.9 + i * 0.12)
			spruehen(b, "ruckfunken", 0.7 + i * 0.3)
			b.beben = math.max(b.beben, r.stark * st.wackeln.ruck / st.wackeln.stoss)
		end)
	end
	am(ab.schloss, function() klang(b, "klick") end)
	am(ab.schloss + sek.schloss * 0.45, function()
		ruhigFaerben(4)
		spruehen(b, "schlossfunken")
	end)
	-- Aufschlag des Schlosses auf dem Podest, dann ein kleiner Hüpfer (Bahn: truheLage)
	am(ab.schloss + sek.schloss * 0.45 + 0.34, function() klang(b, "schlossfall") end)
	am(ab.schloss + sek.schloss * 0.45 + 0.68, function() klang(b, "schlossfall", 1.12, 0.5) end)
	am(ab.oeffnen, function() klang(b, "knarren") end)
	am(ab.enthuellung, function()
		faerben(b, 5)
		b.halt = if b.tempo > 1 then 0 else st.zeitstopp
		b.beben = 1
		b.muenzLos = true
		for _, m in b.muenzen do m.teil.Transparency = 0 end
		klang(b, "stoss")
		spruehen(b, "stoss", 0.75 + 0.07 * b.o.rang)
		spruehen(b, "welle")
		blitzen(b, b.farbe:Lerp(WEISS, 0.6), st.blitz, 0.5)
		b.o.titel.Visible = false
	end)
	am(ab.enthuellung + 0.15, function()
		if b.truhe then b.truhe.entlasten() end
	end)
	am(ab.enthuellung + 0.3, function() spruehen(b, "glitzer") end)
	local da = ab.belohnung + st.gewinn.steigt * 0.55
	am(ab.belohnung, function() klang(b, "fund") end)
	am(da, function()
		anschreiben(b)
		spruehen(b, "glanz")
		W.klang("selten" .. clamp(b.o.rang, 1, 5))
		if b.o.rang >= 4 then klang(b, "jubel") end
		local figur = b.fund and b.fund.figur
		if figur then Regung.geste(figur, "jubel") end
	end)
	-- sehr seltene Funde: Druckwellen, Beben und ein Leuchten über den ganzen Bildschirm (höchstens gut zwei je Sekunde)
	if b.o.rang >= st.gross.ab then
		am(da, function()
			klang(b, "gross")
			blitzen(b, b.farbe, st.gross.blitz, 0.9)
		end)
		for i = 1, st.gross.wellen do
			am(da + (i - 1) * st.gross.abstand, function()
				b.beben = math.max(b.beben, st.gross.wackeln / st.wackeln.stoss * (1 - 0.25 * (i - 1)))
				spruehen(b, "welle")
				spruehen(b, "glanz", 0.8)
			end)
		end
	end
	am(ab.abschluss, function()
		if b.schau then
			b.schau:Destroy()
			b.schau = nil
		end
		fachZeigen(b)
		klang(b, "flug")
		klang(b, "zerfall")
		spruehen(b, "splitter")
		local e = b.spruehen.glanz
		if e then e.Rate, e.Enabled = st.schweif[b.stufe], st.schweif[b.stufe] > 0 end -- Schweif
	end)
	am(ab.abschluss + sek.abschluss * 0.35, function() spruehen(b, "splitter", 0.6) end)
	am(ab.abschluss + sek.abschluss * 0.72, function()
		local e = b.spruehen.glanz
		if e then e.Rate, e.Enabled = 0, false end
		klang(b, "inventar")
		if b.fund then
			b.fund.weg()
			b.fund = nil
		end
		fachFuellen(b)
	end)
	table.sort(b.plan, function(x: any, y: any) return x.zeit < y.zeit end)
end

-- Truhe: Ort, Deckel, Schloss zu jeder Filmzeit
local function truheLage(b: Lauf, t: number): (CFrame, Truhenbau.Lage)
	local ab, sek, st = b.ab, b.sek, b.st
	local hoch, kipp, dreh, nick, spalt = 0, 0, 0, 0, 0
	local k = t / (sek.ankunft * 0.62)
	if k < 1 then
		hoch = 9 * (1 - k * k)
		dreh = -0.9 * (1 - k)
		kipp = 0.12 * (1 - k)
	else
		local r = (t - sek.ankunft * 0.62) / 0.24
		if r < 1 then
			hoch = 0.3 * 4 * r * (1 - r)
			nick = -0.05 * sin(r * PI)
		end
	end
	for _, r in st.rucke do
		local s = (t - ab.spannung - r.ab * sek.spannung) / r.sek
		if s > 0 and s < 1 then
			local leiser = (1 - s) * (1 - s)
			kipp += sin(s * PI * 6) * 0.1 * r.stark * leiser
			hoch += math.abs(sin(s * PI * 3)) * 0.24 * r.stark * leiser
			nick += sin(s * PI * 4) * 0.035 * r.stark * leiser
			spalt = math.max(spalt, sin(math.min(1, s * 1.6) * PI) * 0.04 * r.stark) -- der Deckel will auf, das Schloss hält ihn
		end
	end
	-- Schloss: dreht sich, springt dann ab und bleibt vor der Truhe liegen
	local s = (t - ab.schloss) / sek.schloss
	local schloss = CF()
	local riegel = aus((s - 0.4) / 0.4)
	if s > 0 then
		local q = WINKEL(0, 0, -PI / 2 * weich(s / 0.36))
		local mitte = CF(0, 1.68, 1.44)
		local r = (t - ab.schloss - sek.schloss * 0.45)
		if r > 0 then
			-- Wurf nach vorn, ein Aufprall, dann liegt es flach
			local y, z, flach = 1.9 * r - 17 * r * r, 5 * r, r / 0.42
			if flach >= 1 then
				local e = math.min(1, (r - 0.42) / 0.26)
				y, z, flach = -1.52 + 0.24 * 4 * e * (1 - e), 2.1 + 0.4 * e, 1
			end
			schloss = CF(0.35 * math.min(1, r), math.max(-1.52, y), z) * mitte * WINKEL(-PI / 2 * flach, 0, 0) * q * mitte:Inverse()
		else
			schloss = mitte * q * mitte:Inverse()
		end
	end
	local auf = math.max(spalt, feder(t - ab.oeffnen, st.deckel.tempo, st.deckel.federn))
	-- Rückstoß beim Lichtstoß: die Truhe nickt nach hinten und kommt weich zurück
	local r = t - ab.enthuellung
	if r > 0 then nick -= 0.07 * exp(-r * 5) * sin(r * 13) end
	-- Kippen um die Kante, die am Boden bleibt
	local seite = if kipp > 0 then -2.2 else 2.2
	local hinten = if nick > 0 then 1.6 else -1.6
	local c = CF(Truhen.ORT + V(0, hoch, 0)) * CF(seite, 0, hinten) * WINKEL(nick, dreh, kipp) * CF(-seite, 0, -hinten)
	return c, { auf = auf, riegel = riegel, schloss = schloss }
end
TF.truheLage = truheLage -- für die Prüfung

-- Wie stark leuchtet die Truhe gerade? 0 = kaum, 1 = normal, 2 = weißglühend
local function glutBei(b: Lauf, t: number): number
	local ab, sek = b.ab, b.sek
	if t < ab.spannung then return 0.55 end
	if t < ab.schloss then
		-- beschleunigt steigt die Glut nur gleichmäßig: Drei Rucke und der Lichtstoß in einer Sekunde wären ein Flackern
		local mal = if b.tempo > 1 then 0 else 1
		local g = 0.55 + 0.35 * (t - ab.spannung) / sek.spannung
		for _, r in b.st.rucke do
			local s = (t - ab.spannung - r.ab * sek.spannung) / (r.sek + 0.18)
			if s > 0 and s < 1 then g += 0.55 * r.stark * (1 - s) * mal end
		end
		return g
	end
	if t < ab.enthuellung then return 1 + 0.5 * (t - ab.schloss) / (ab.enthuellung - ab.schloss) end
	return 0.85 + 0.8 * exp(-(t - ab.enthuellung) * 2.6)
end

local function grundBei(ort: Vector3): number return if ort.X * ort.X + ort.Z * ort.Z < 4.8 * 4.8 then 0 else BODEN + 0.3 end
local function muenzenFallen(b: Lauf, h: number)
	local mz = b.st.muenzen
	for _, m in b.muenzen do
		if m.still then continue end
		m.v -= V(0, mz.fall * h, 0)
		m.ort += m.v * h
		m.dreh += h * (if m.prall == 0 then 12 else 5)
		if m.legt > 0 then
			-- ausrollen: kippt weich auf die flache Seite und rutscht dabei ein letztes Stück
			m.legt = math.min(1, m.legt + h / 0.26)
			local k = weich(m.legt)
			local rest = m.winkel * (1 - k)
			m.ort += V(m.v.X, 0, m.v.Z) * h * (1 - k)
			m.ort = V(m.ort.X, grundBei(m.ort) + 0.29 * sin(rest) + 0.05 * cos(rest), m.ort.Z)
			if m.legt >= 1 then m.still = true end
			continue
		end
		-- je steiler sie steht, desto höher liegt ihre Mitte, wenn sie aufsetzt
		local steil = math.abs((CFrame.fromAxisAngle(m.w, m.dreh) * V(0, 1, 0)).Y)
		local grund = grundBei(m.ort) + 0.29 * math.sqrt(math.max(0, 1 - steil * steil)) + 0.05 * steil
		-- was wieder auf die Truhe fällt, rutscht zur Seite ab
		if m.v.Y < 0 and m.ort.Y < 2.4 and m.ort.Y > 1.2 and math.abs(m.ort.X) < 2.5 and math.abs(m.ort.Z) < 1.9 then m.v = V(m.v.X * 1.02 + (if m.ort.X < 0 then -1 else 1) * h * 40, m.v.Y, m.v.Z + h * 46) end
		if m.ort.Y <= grund and m.v.Y < 0 then
			m.prall += 1
			m.ort = V(m.ort.X, grund, m.ort.Z)
			if m.prall >= 2 then
				local lage = CFrame.fromAxisAngle(m.w, m.dreh)
				local a = lage * V(0, 1, 0)
				local ziel = V(0, if a.Y < 0 then -1 else 1, 0)
				local achse = a:Cross(ziel)
				m.legt, m.lage = 0.001, lage
				m.achse = if achse.Magnitude > 0.001 then achse.Unit else V(1, 0, 0)
				m.winkel = math.acos(clamp(a:Dot(ziel), -1, 1))
				m.v = V(m.v.X * 0.7, 0, m.v.Z * 0.7)
				-- nicht in eine andere Münze hinein: Die spätere rutscht zur Seite
				for _, x in b.muenzen do
					if x == m or x.legt <= 0 then continue end
					local d = V(m.ort.X - x.ort.X, 0, m.ort.Z - x.ort.Z)
					if d.Magnitude < 0.9 then m.v = (if d.Magnitude > 0.01 then d.Unit else V(1, 0, 0)) * 5 end
				end
				if m.prall == 2 and b.klirr < 6 then
					b.klirr += 1
					klang(b, "muenze", 0.9 + 0.09 * b.klirr, 0.5)
				end
			else
				m.v = V(m.v.X * 0.6, -m.v.Y * mz.prall, m.v.Z * 0.6)
				if b.klirr < 6 and b.t >= b.klirrAb then
					b.klirr += 1
					b.klirrAb = b.t + 0.08
					klang(b, "muenze", 0.9 + 0.09 * b.klirr)
				end
			end
		end
	end
end

-- Zerfall: Eine Welle läuft von oben nach unten durch die Truhe. Kleine Teile leuchten auf, steigen hoch und werden dabei klein;
-- große verblassen in ihrer eigenen Farbe und zerspringen dabei in viele kleine Splitter
local function zerspringen(b: Lauf, cf: CFrame, g: Vector3, zahl: number, nr: number)
	local st, F = b.st.splitter, b.st.farben
	for i = 1, zahl do
		if b.splitterZahl >= st.zahl[b.stufe] then return end
		b.splitterZahl += 1
		local n = b.splitterZahl
		local z1, z2, z3 = (n * 0.618) % 1, (n * 0.377 + nr * 0.21) % 1, (n * 0.271 + 0.4) % 1
		local ort = (cf * V((((i - 0.5) / zahl) - 0.5) * g.X * 0.9, (z2 - 0.5) * g.Y * 0.8, (z3 - 0.5) * g.Z * 0.8)) - Truhen.ORT
		local s = st.klein + (st.gross - st.klein) * z1 * z1
		local gr = V(s, s * (0.35 + 0.6 * z2), s * (0.6 + 0.9 * z3))
		local p = teil(b.ordner :: Folder, "Splitter", gr, CF(ort) * WINKEL(z1 * 6, z2 * 6, z3 * 6), ({ F.licht, F.hell, F.tief, F.licht, F.silber })[n % 5 + 1], if n % 5 == 4 then METALL else NEON, if n % 2 == 0 then Enum.PartType.Wedge else nil)
		-- nach außen und nach oben, je weiter vorn, desto mehr auf die Kamera zu
		local weg = V(ort.X, 0, ort.Z)
		weg = if weg.Magnitude > 0.1 then weg.Unit else V(0, 0, 1)
		table.insert(b.splitter, { teil = p, ab = b.t, ort = ort, v = weg * (1.2 + 3.4 * z2) + V((z3 - 0.5) * 2, 2.6 + 4.2 * z1, 0), g = gr, cf = p.CFrame.Rotation, w = V(z1 - 0.5, z2 - 0.5, z3 - 0.5) * 14 })
	end
end
local function zerfallen(b: Lauf, k: number)
	local truhe = b.truhe
	if not truhe then return end
	local F = b.st.farben
	local toene = { F.licht, F.hell, F.tief, F.licht }
	local z: any = b.zerfall
	if not z then
		z = {}
		for i, s in truhe.stuecke do
			local c = s.teil.CFrame
			local ort = c.Position - Truhen.ORT
			local g = s.teil.Size
			table.insert(z, { s = s, ab = 0.42 * clamp(1 - ort.Y / 5.2, 0, 1) + 0.1 * ((i * 0.618) % 1), g = g, cf = c, w = V(ort.X * 0.35 + sin(i * 2.4) * 0.5, 1.2 + ((i * 0.377) % 1) * 1.6, ort.Z * 0.3 + cos(i * 1.7) * 0.5), gross = math.max(g.X, g.Y, g.Z) > b.st.splitter.ab, sagt = false })
		end
		b.zerfall = z
	end
	for i = #z, 1, -1 do
		local x = z[i]
		local r = (k - x.ab) / (if x.gross then 0.13 else 0.36)
		if r <= 0 then continue end
		local p = x.s.teil
		if not x.sagt then
			x.sagt = true
			if not x.gross then
				p.Material = NEON
				p.Color = toene[i % 4 + 1]
			end
			-- die Zahl der Splitter wächst mit der Größe; die Obergrenze je Grafikstufe steht in Truhen.luau
			if x.gross then zerspringen(b, x.cf, x.g, 2 + math.min(4, math.ceil(math.max(x.g.X, x.g.Y, x.g.Z))), i) end
		end
		if r >= 1 then
			p:Destroy()
			z[i] = z[#z]
			table.remove(z)
			continue
		end
		if x.gross then
			p.Transparency = r
		else
			local g = x.g * (1 - r * r)
			p.Size = V(math.max(0.05, g.X), math.max(0.05, g.Y), math.max(0.05, g.Z))
			p.CFrame = CF(x.w * r) * x.cf * WINKEL(r * x.w.Z * 2, r * x.w.X * 2, 0)
		end
	end
	local sek = b.st.splitter.sek
	for i = #b.splitter, 1, -1 do
		local x = b.splitter[i]
		local s = b.t - x.ab
		local r = s / sek
		if r >= 1 then
			x.teil:Destroy()
			table.remove(b.splitter, i)
			continue
		end
		local g = x.g * (1 - r * r * r)
		x.teil.Size = V(math.max(0.05, g.X), math.max(0.05, g.Y), math.max(0.05, g.Z))
		x.teil.CFrame = CF(Truhen.ORT + x.ort + x.v * s * (1 - 0.35 * r) - V(0, 3.5 * s * s, 0)) * WINKEL(x.w.X * s, x.w.Y * s, x.w.Z * s) * x.cf
	end
	for i, m in b.muenzen do
		local r = clamp((k - 0.1 - 0.02 * i) / 0.4, 0, 1)
		if r >= 1 then m.teil.Transparency = 1 elseif r > 0 then m.teil.Size = V(0.1, 0.58, 0.58) * (1 - r * 0.9) end
	end
end

-- ---------- Kamera ----------
local function kameraBei(b: Lauf, t: number): (Vector3, Vector3, number)
	local ab, sek, K = b.ab, b.sek, b.st.kamera
	local p, n, w = K.ankunft.von, K.ankunft.nach, K.ankunft.weite
	local function zu(z: Truhen.Blick, k: number)
		if k <= 0 then return end
		p, n, w = p:Lerp(z.von, k), n:Lerp(z.nach, k), w + (z.weite - w) * k
	end
	zu(K.nah, weich((t - ab.ankunft - sek.ankunft * 0.5) / (sek.spannung + sek.ankunft * 0.5)))
	zu(K.schloss, weich((t - ab.schloss + 0.25) / (sek.schloss + 0.2)))
	-- weicht dem aufschwingenden Deckel erst nur aus; den Rest des Wegs wirft sie der Lichtstoß zurück
	zu(K.stoss, if t < ab.enthuellung then 0.32 * weich((t - ab.oeffnen + 0.06) / (sek.oeffnen + 0.06)) else 0.32 + 0.68 * aus((t - ab.enthuellung) / 0.5))
	zu(K.fund, weich((t - ab.belohnung + 0.2) / 1.5))
	zu(K.ende, weich((t - ab.abschluss) / (sek.abschluss * 0.8)))
	return p, n, w
end
TF.kameraBei = kameraBei -- für die Prüfung
local function sichtweite(weite: number, cam: Camera): number
	-- schmale Bildschirme (Handy hochkant): weiter öffnen, damit die Truhe in der Breite ganz zu sehen bleibt
	local vp = cam.ViewportSize
	local seite = if vp and vp.Y > 1 then vp.X / vp.Y else 1.78
	return clamp(math.deg(2 * math.atan(math.tan(math.rad(weite) / 2) * math.max(1, 1.15 / seite))), 20, 100)
end

local function raeumen(b: Lauf)
	if b.fund then
		b.fund.weg()
		b.fund = nil
	end
	if b.ordner then
		b.ordner:Destroy()
		b.ordner = nil
	end
	for _, x in { b.blitz, b.schau, b.beutel } :: { any } do x:Destroy() end
	b.blitz, b.schau, b.beutel, b.truhe, b.lampe, b.halo, b.zerfall = nil, nil, nil, nil, nil, nil, nil
	table.clear(b.spruehen)
	table.clear(b.strahlen)
	table.clear(b.saeulen)
	table.clear(b.muenzen)
	table.clear(b.anker)
	table.clear(b.plan)
	table.clear(b.ring)
	table.clear(b.splitter)
end
-- Kamera so zurückgeben, wie sie war. Hat der Spieler inzwischen eine andere Figur (gestorben, neu eingestiegen), gehört sie der neuen.
local function kameraZurueck(b: Lauf)
	local m = b.merk
	b.merk = nil
	if not m then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local figur = Players.LocalPlayer.Character
	local hum = figur and figur:FindFirstChildOfClass("Humanoid")
	if figur and hum and hum.Health > 0 and figur:FindFirstChild("HumanoidRootPart") and m.typ == Enum.CameraType.Scriptable then
		-- Beim Start gehörte die Kamera niemandem (die Figur kam gerade erst an). Jetzt lebt sie: Die Kamera folgt ihr, sonst bliebe sie bis zum nächsten Leben stehen
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = hum
	elseif figur == m.figur then
		cam.CameraType = m.typ
		if m.folgt and m.folgt.Parent then cam.CameraSubject = m.folgt end
		cam.CFrame = m.ort
	elseif hum then
		cam.CameraType = Enum.CameraType.Custom
		cam.CameraSubject = hum
	end -- sonst: keine Figur; dann stellt Main.client die kreisende Kamera im selben Bild selbst
	cam.FieldOfView = m.weite
end

-- ---------- Nach außen ----------
-- Das Menü zeigt Kisten: Die Töne schon jetzt laden, damit der erste Film nicht mit Ersatztönen läuft
local geladen = false
function TF.vorbereiten()
	if geladen then return end
	geladen = true
	local namen: { string }, da: { [string]: boolean } = {}, {}
	for _, st in Truhen.STUFEN do
		for _, l in st.toene do
			for _, k in l do
				if not da[k.ton] then
					da[k.ton] = true
					table.insert(namen, k.ton)
				end
			end
		end
	end
	task.spawn(Ton.nameVorladen, namen)
end
function TF.laeuft(): boolean return lauf ~= nil end
-- Für Prüfung und Bilder: der laufende Film
function TF.stand(): any return lauf end

-- Alles weg, Kamera zurück. Darf jederzeit und beliebig oft gerufen werden.
function TF.zu()
	local b = lauf
	if not b then return end
	lauf = nil
	b.fertig = true
	raeumen(b)
	kameraZurueck(b)
	Glas.kammer(false)
end

-- Tippen: das erste Mal schneller, das zweite Mal Schluss. true = der Film hat den Tipp verbraucht und läuft weiter
function TF.tipp(): boolean
	local b = lauf
	if not b or b.fertig then return false end
	if os.clock() - b.anfang < Truhen.TIPP_AB * b.o.tempo then return true end -- der zweite Tipp eines Doppeltipps auf „Öffnen“
	if b.tempo <= 1 then
		b.tempo = Truhen.TEMPO
		b.halt = 0
		return true
	end
	b.fertig = true
	return false
end

-- Siegerehrung oder Kernfall brauchen die Kamera: Der Film ist vorbei, ohne sie noch einmal anzufassen
function TF.abgeben()
	local b = lauf
	if not b then return end
	b.merk = nil
	TF.zu()
end

local function aufbauen(b: Lauf)
	local f = Instance.new("Folder")
	f.Name = "Truhenkammer"
	b.ordner = f
	kammer(b)
	local t = Truhenbau.bauen(b.st.modell, { fein = b.stufe, innen = true, vorn = true })
	b.truhe = t
	t.modell.Parent = f
	b.blitz = W.neu("Frame", { Name = "Blitz", BackgroundColor3 = WEISS, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 47 }, b.o.film)
	f.Parent = workspace
	planen(b)
	faerben(b, 1)
	local m = TF.messung
	m.teile, m.strahlen, m.lichter = 0, 0, 0
	for _, x in f:GetDescendants() do
		if x:IsA("BasePart") then m.teile += 1 elseif x:IsA("Beam") then m.strahlen += 1 elseif x:IsA("PointLight") or x:IsA("SpotLight") then m.lichter += 1 end
	end
	m.muenzen = #b.muenzen
end

-- Spielt den Film und wartet bis zum Ende. false = diese Kiste hat keinen (oder es ging etwas schief): Dann zeigt Kiste.luau den alten.
-- Danach bleibt die leere Kammer als Hintergrund der Karten stehen, bis TF.zu() gerufen wird.
function TF.spielen(o: Wahl): boolean
	TF.zu()
	local st = Truhen.stufe(o.kiste)
	local cam = workspace.CurrentCamera
	if not st or not cam then return false end
	local d = st.dauer
	local phasen: { Phase }, ab: { [string]: number }, sek: { [string]: number } = {}, {}, {}
	local t = 0
	for _, x in { { "ankunft", d.ankunft }, { "spannung", d.spannung }, { "schloss", d.schloss }, { "oeffnen", d.oeffnen }, { "enthuellung", d.enthuellung }, { "belohnung", d.belohnung[math.max(1, o.rang)] or d.belohnung[1] }, { "abschluss", d.abschluss } } :: { { any } } do
		table.insert(phasen, { name = x[1], ab = t, sek = x[2] })
		ab[x[1]], sek[x[1]] = t, x[2]
		t += x[2]
	end
	local ruhig = false
	pcall(function() ruhig = GuiService.ReducedMotionEnabled == true end) -- „weniger Bewegung“ in Roblox: kein Wackeln, kein Blitz
	local b: Lauf = {
		o = o, st = st, stufe = clamp(Leistung.stufe, 1, 3), t = 0, ende = t, tempo = 1, halt = 0, fertig = false, ruhig = ruhig, phasen = phasen, ab = ab, sek = sek, plan = {}, planNr = 1, ordner = nil, anker = {}, truhe = nil, spruehen = {},
		strahlen = {}, saeulen = {}, lampe = nil, muenzen = {}, muenzLos = false, klirr = 0, klirrAb = 0, farbe = WEISS, stufenNr = 0, glut = 0.55, glutAlt = -1, farbeAlt = nil, halo = nil, fund = nil, fundOrt = nil, ring = {}, blitz = nil, schau = nil, beutel = nil,
		beben = 0, zerfall = nil, splitter = {}, splitterZahl = 0, anfang = os.clock(), farbAb = 0, merk = nil, kameraAn = false, letzte = nil, letzteLage = "", gebaut = false,
	}
	lauf = b
	local ok, f = pcall(aufbauen, b)
	if not ok then
		warn("[Blechduell] Truhenfilm: " .. tostring(f))
		TF.zu()
		return false
	end
	b.merk = { typ = cam.CameraType, folgt = cam.CameraSubject, ort = cam.CFrame, weite = cam.FieldOfView, figur = Players.LocalPlayer.Character }
	b.gebaut = true
	Glas.kammer(true) -- die Kammer soll man scharf sehen
	-- Notbremse: Ruft niemand TF.bild auf, geht es trotzdem weiter
	local bis = os.clock() + b.ende * o.tempo * 1.6 + 3
	while lauf == b and not b.fertig and os.clock() < bis do task.wait() end
	if lauf ~= b then return true end
	b.fertig = true
	-- Truhe, Fund und Schrift gehen; Kammer, Licht und ein paar Funken bleiben hinter den Karten
	if b.fund then
		b.fund.weg()
		b.fund = nil
	end
	if b.truhe then
		b.truhe.modell:Destroy()
		b.truhe = nil
	end
	for _, x in { b.schau, b.beutel } :: { any } do x:Destroy() end
	b.schau, b.beutel, b.zerfall = nil, nil, nil
	for _, l in { b.muenzen, b.splitter } :: { any } do
		for _, m in l do m.teil:Destroy() end
		table.clear(l)
	end
	for _, p in b.ring do p:Destroy() end
	table.clear(b.ring)
	for _, s in b.strahlen do s.beam.Enabled = false end
	for _, s in b.saeulen do s.Enabled = false end
	if b.spruehen.glanz then b.spruehen.glanz.Enabled = false end
	faerben(b, 5)
	Glas.kammer(false) -- hinter den Karten wird es wieder weich
	return true
end

-- Ruhezustand der Schaustücke in der Lobby: Ihre Kristalle und Fugen atmen langsam (nur auf dem eigenen Rechner, nicht auf „Niedrig“, nur in der Nähe).
-- Achtmal je Sekunde eine neue Farbe für rund zwei Dutzend Teile je Truhe; mehr kostet es nicht
local ruhende: { { teil: BasePart, farbe: Color3, saat: number } } = {}
local ruheAb, suchAb = 0, 0
TF.ruhende = ruhende -- für die Prüfung
local function ruhen()
	local jetzt = os.clock()
	if jetzt < ruheAb then return end
	ruheAb = jetzt + 0.125
	local st = Truhen.STUFEN.episch
	local lobby = workspace:FindFirstChild("Lobby")
	local cam = workspace.CurrentCamera
	if Leistung.stufe < 2 or not lobby or not cam then
		for _, x in ruhende do x.teil.Color = x.farbe end
		table.clear(ruhende)
		return
	end
	if jetzt >= suchAb then
		-- Die Lobby kommt stückweise an und wird manchmal neu gebaut: alle paar Sekunden nachsehen
		suchAb = jetzt + 5
		local kennt: { [BasePart]: Color3 } = {}
		for _, x in ruhende do kennt[x.teil] = x.farbe end
		table.clear(ruhende)
		for i, name in { "Truhe", "TruheKlein" } do
			local eins = lobby:FindFirstChild(name, true)
			for _, t in if eins and eins.Parent then eins.Parent:GetChildren() else {} do
				if t.Name == name and t:IsA("BasePart") and t.Material == NEON then table.insert(ruhende, { teil = t, farbe = kennt[t] or t.Color, saat = i * 1.3 }) end
			end
		end
	end
	local r = st.ruhe
	local eins = ruhende[1]
	if not eins or (eins.teil.Position - cam.CFrame.Position).Magnitude > r.weit then return end
	for _, x in ruhende do
		local h = sin(jetzt * 2 * PI / r.sek + x.saat)
		x.teil.Color = if h > 0 then x.farbe:Lerp(WEISS, h * r.stark) else x.farbe:Lerp(SCHWARZ, -h * r.stark)
	end
end

-- Jedes Bild: Zeit weiter, Ereignisse, Truhe, Münzen, Fund, Licht, Kamera. true = die Kamera gehört dem Film
function TF.bild(cam: Camera, dt: number): boolean
	local b = lauf
	if not b then ruhen() end
	if not b or not b.gebaut then return false end
	-- Neue Figur (Matchstart, neues Leben): Der Spieler muss sehen, wo er steht. Der Film ist vorbei, die Karten erscheinen über der echten Ansicht
	local neueFigur = Players.LocalPlayer.Character
	if b.merk and neueFigur and neueFigur ~= b.merk.figur and neueFigur:FindFirstChildOfClass("Humanoid") then
		TF.zu()
		return false
	end
	local ab, sek, st = b.ab, b.sek, b.st
	local echt = clamp(dt, 0, 0.25)
	-- Filmzeit in kleinen Schritten: Auch nach einem Ruckler fällt keine Münze durch den Boden und kein Ereignis aus
	if not b.fertig then
		local rest = echt / math.max(0.001, b.o.tempo) * b.tempo
		if b.halt > 0 then
			local h = math.min(b.halt, rest)
			b.halt -= h
			rest -= h
		end
		while rest > 0 and lauf == b do
			local h = math.min(rest, 1 / 30)
			rest -= h
			b.t += h
			while b.plan[b.planNr] and b.plan[b.planNr].zeit <= b.t do
				b.planNr += 1
				b.plan[b.planNr - 1].tu()
				if b.halt > 0 then rest = 0 end
			end
			if b.muenzLos and b.t < ab.abschluss + 0.1 then muenzenFallen(b, h) end
			b.beben *= exp(-h * 6)
		end
		if b.t >= b.ende then b.fertig = true end
	end
	local t = b.t
	-- Truhe
	local truhe = b.truhe
	if truhe and not b.fertig then
		if t < ab.abschluss then
			local c, lage = truheLage(b, t)
			local a = lage.auf or 0
			-- steht sie still, wird auch nichts bewegt
			local merk = string.format("%.3f %.3f %s", a, lage.riegel or 0, tostring(t < ab.oeffnen and lage.schloss ~= nil and t > ab.schloss))
			local p0 = b.letzte
			if merk ~= b.letzteLage or not p0 or p0.Position ~= c.Position or p0.UpVector ~= c.UpVector or t < ab.belohnung then
				b.letzte, b.letzteLage = c, merk
				truhe.stell(c, lage)
			end
			local g = math.floor(glutBei(b, t) * 16 + 0.5) / 16
			if g ~= b.glutAlt or b.farbeAlt ~= b.farbe then
				b.glutAlt, b.farbeAlt = g, b.farbe
				truhe.leuchten(g, b.farbe, 0.85)
			end
		else
			zerfallen(b, (t - ab.abschluss) / sek.abschluss)
		end
	end
	if b.muenzLos and not b.fertig then
		for _, m in b.muenzen do
			if m.still and m.prall < 0 then continue end
			local o = Truhen.ORT + m.ort
			if m.still then
				m.prall = -1 -- liegt: noch einmal stellen, dann Ruhe
				m.teil.CFrame = CF(o) * CFrame.fromAxisAngle(m.achse, m.winkel) * m.lage * LIEGT
			elseif m.legt > 0 then
				m.teil.CFrame = CF(o) * CFrame.fromAxisAngle(m.achse, m.winkel * weich(m.legt)) * m.lage * LIEGT
			else
				m.teil.CFrame = CF(o) * CFrame.fromAxisAngle(m.w, m.dreh) * LIEGT
			end
		end
	end
	-- Lampe und Strahlen
	local offen = t - ab.enthuellung
	local kraft = 0
	if offen > 0 and not b.fertig then
		kraft = (0.62 + 0.38 * exp(-offen * 2.4)) * aus(offen / 0.16)
		if t > ab.belohnung then kraft *= 1 - 0.42 * weich((t - ab.belohnung) / 0.8) end
		if t > ab.abschluss then kraft *= 1 - weich((t - ab.abschluss) / (sek.abschluss * 0.6)) end
	elseif t < ab.schloss and not b.fertig then
		kraft = 0
	end
	local lampe = b.lampe
	if lampe then
		local mal = 1 / 2 ^ (tonumber(Lighting.ExposureCompensation) or 0)
		lampe.Brightness = (if b.fertig then st.licht.truhe * 0.7 elseif offen > 0 then st.licht.truhe + (st.licht.stoss - st.licht.truhe) * exp(-offen * 3) else st.licht.truhe * glutBei(b, t)) * mal
		local p = b.anker.Glut
		-- vor der Truhe, beim Lichtstoß über ihr, dann vor dem Fund: Auch ein dunkler Skin soll leuchten
		local vorne = weich((t - ab.belohnung) / 0.7)
		if p then p.CFrame = CF(Truhen.ORT + (if offen > 0 then V(0, 3.6, 1.9):Lerp(V(1.2, st.gewinn.hoch + 0.9, 4.4), vorne) else V(0, 2.4, 2.6))) end
		if vorne > 0 and not b.fertig then
			lampe.Color = b.farbe:Lerp(rgb(255, 246, 236), 0.75 * vorne)
			lampe.Brightness += st.licht.fund * vorne * mal
			-- beim Flug fliegt das Licht vor ihm mit, sonst wäre er am Rand der Kammer fast schwarz
			if p and b.fundOrt and t > ab.abschluss then p.CFrame = CF(p.Position:Lerp(Truhen.ORT + b.fundOrt + (kameraBei(b, t) - b.fundOrt) * 0.35, weich((t - ab.abschluss) / 0.3))) end
		end
	end
	if not b.fertig then
		for _, s in b.strahlen do
			local w = s.w + sin(t * 0.7 + s.saat) * 0.06 + (if offen > 0 then 0.05 * offen else 0) * sin(s.saat)
			local l = s.lang * (0.35 + 0.65 * aus(offen / 0.35))
			s.ende.Position = V(sin(w) * l, cos(w) * l, 0)
			s.beam.Brightness = kraft * (0.75 + 0.25 * sin(t * 1.6 + s.saat))
		end
		for i, s in b.saeulen do s.Brightness = kraft * (if i == 1 then 1.1 else 0.9 * exp(-math.max(0, offen) * 1.1)) end
	end
	-- Kamera
	local p, n, w = kameraBei(b, t)
	if b.fertig then
		local d = os.clock() * 0.12
		p += V(sin(d) * 0.8, 0, 0)
	end
	local seit = os.clock()
	if b.beben > 0.01 and not b.ruhig and not b.fertig then
		local s = b.beben * st.wackeln.stoss
		n += V(sin(seit * 61) * s, sin(seit * 53) * s * 0.8, 0)
		if offen > 0 then w -= 2.5 * b.beben end
	end
	w = sichtweite(w, cam)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = w
	local blick = CFrame.lookAt(Truhen.ORT + p, Truhen.ORT + n)
	cam.CFrame = blick
	-- Der Fund: steigt sich drehend auf, schwebt, fliegt dann im Bogen zum Fach oben rechts
	local fund = b.fund
	if fund and not b.fertig and t >= ab.belohnung then
		local g = st.gewinn
		local k = (t - ab.belohnung) / g.steigt
		local e = aus(k)
		local y = 0.6 + (g.hoch - 0.6) * (e + 0.05 * sin(clamp(k, 0, 1) * PI)) + 0.1 * sin(math.max(0, t - ab.belohnung - g.steigt) * 2.2)
		local dreh = (1 - e) * -g.drehungen * 2 * PI + 0.18 * sin((t - ab.belohnung) * 1.3)
		local ort = V(0, y, 0.2)
		local mass = 1
		local u = (t - ab.abschluss) / (sek.abschluss * 0.72)
		if u > 0 then
			-- Ziel: der Punkt hinter dem Fach, noch vor Säulen und Wand. Dabei wird der Fund wirklich kleiner, sodass er am Ende in den Ring passt
			local vp = cam.ViewportSize
			local seite = if vp and vp.Y > 1 then vp.X / vp.Y else 1.78
			local tief = math.min(9.5, 10.5 / math.max(1, seite * 0.62))
			local halb = math.tan(math.rad(w) / 2) * tief
			local ziel = blick * V((TF.FACH.x * 2 - 1) * halb * seite, (1 - TF.FACH.y * 2) * halb, -tief) - Truhen.ORT
			local z = u * u * (3 - 2 * u)
			local mitte = V(-1.4, g.hoch + 1.3, 1.5)
			ort = ort:Lerp(mitte, z):Lerp(mitte:Lerp(ziel, z), z)
			dreh += z * 2 * PI
			-- klein sieht jeder Bildschirm gleich viel davon: Größe am Ziel im Verhältnis zur Bildhöhe
			mass = 1 + (g.klein * tief / 9.5 * math.tan(math.rad(w) / 2) / 0.404 - 1) * clamp(z * 1.15, 0, 1)
			mass = math.floor(mass * 50 + 0.5) / 50
		end
		b.fundOrt = ort
		fund.stell(ort, dreh, mass, t - ab.belohnung)
		local a = b.anker.Fund
		if a then a.CFrame = CF(Truhen.ORT + ort) end
		ringStellen(b, ort, k, u)
	end
	-- Solange der Film läuft, bleibt die eigene Figur stehen: Man sieht ja nicht, wohin sie läuft
	local figur = Players.LocalPlayer.Character
	local hum = figur and figur:FindFirstChildOfClass("Humanoid")
	if hum then hum:Move(V(0, 0, 0)) end
	TF.messung.bilder += 1
	TF.messung.sekunden += dt
	return true
end

return TF
