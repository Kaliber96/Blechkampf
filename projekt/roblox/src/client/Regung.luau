--!strict
-- Bewegung der Roboter: gehen, ducken, rutschen, springen, atmen, zielen, Rückstoß, Treffer-Zucken, Blinzeln und das Zerfallen beim Abschuss.
-- Alles hier ist nur Bild auf dem eigenen Rechner. Verstellt wird allein Motor6D.Transform der Gelenke aus Bau.luau (das überträgt Roblox nicht);
-- die Trefferzonen „Head“, „Rumpf“, „Visier“, „Sockel“ und „Schweber“ hängen fest an der Wurzel und bewegen sich nie mit.
-- Rechenzeit: nah jedes Bild, bis 95 Studs jedes 2., dann jedes 3. Bild, ab 150 Studs, hinter der Kamera oder in der eigenen Ich-Sicht gar nicht.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local Leistung = require(script.Parent.Leistung)
local SkinLeben = require(script.Parent.SkinLeben)
local Waffe = require(script.Parent.Waffe)
local Effekte = require(script.Parent.Effekte)
local ZmEinbruch = require(script.Parent.ZmEinbruch) -- Zombies klettern herein
local Ton = require(script.Parent.Ton)

local G = {}
G.FERN = 150 -- ab hier bewegt sich nichts mehr (Studs)
G.aufstehen = true -- neue Zombies ohne Einstieg graben sich aus dem Boden; im Spiel hat jeder einen (ZmEinbruch.luau). (aus für Prüfungen, die sofort eine laufende Figur brauchen)
G.gerechnet = 0 -- so viele Figuren wurden im letzten Bild bewegt (für die Prüfung)

local PI, ZWEIPI = math.pi, math.pi * 2
local sin, cos, atan2, sqrt, exp, clamp, max, min = math.sin, math.cos, math.atan2, math.sqrt, math.exp, math.clamp, math.max, math.min
local neuCF, winkelCF = CFrame.new, CFrame.Angles

local BEIN = Bau.BEIN
local STEHT = 2.3 -- Abstand Wurzel–Boden im Stand (Studs bei Größe 1)
local GESTRECKT = 2 * BEIN.l
local WEICH_AB = GESTRECKT * 0.92

-- Ein Fuß des Kampfroboters. x (rechts), z (hinten), h (Höhe über dem Boden), k (Ferse hoch > 0), g (Drehung) gegen die Wurzel; w… dieselbe Stelle in der Welt:
-- Ein stehender Fuß bleibt dort, was auch immer der Körper tut. e… = Abstand vom gerechneten Weg, klingt in der Luft ab. sk = Fortschritt eines Nachsetz-Schritts im Stand.
type Fuss = {
	x: number, z: number, h: number, k: number, g: number, roll: number, wx: number, wz: number, wg: number,
	ex: number, ez: number, eh: number, ek: number, eg: number, fest: boolean, sk: number, sx: number, sz: number, sg: number, sh: number, sn: number,
}
type Rec = {
	ein: any, einGanz: any, einKriecht: number, einZahl: any, neuDa: boolean, -- klettert gerade herein (ZmEinbruch.luau)
	figur: Model, wurzel: BasePart, hum: Humanoid?, s: number, art: string, zart: number | string, name: string,
	g: { [string]: Motor6D }, augen: { BasePart }, brocken: { BasePart },
	pos: Vector3, v: Vector3, phase: number, saat: number, gier: number, drehTempo: number,
	boden: number?, bodenY: number?, bodenAb: number, luft: number, inLuft: boolean, fall: number, tief: number, rutsch: number,
	stauch: number, stauchV: number, stoss: number, zuckX: number, zuckZ: number, zuckY: number, zuckXV: number, zuckZV: number, zuckYV: number, hp: number,
	ziel: number, nick: number, zielBis: number, blinkAb: number, blinkt: boolean,
	rest: number, neu: boolean, wegSeit: number?, zerfallen: boolean, pruefAb: number,
	schlag: any, schlagSeit: number, hebt: number, bildAb: number, geste: string?, gesteSeit: number, gesteAb: number, ganz: CFrame?, anzug: number, gelandet: boolean,
	vl: Vector3, psi: number, zurueck: boolean, ax: number, axV: number, az: number, azV: number, rx: number, rz: number,
	schussVon: Vector3?, schussSeit: number, schlagAus: number, schlagHand: number,
	gegner: Rec?, gegnerAb: number, nahe: number, blickG: number, blickN: number, lang: number, steigt: number, staub: number, glut: BasePart?, puls: number,
	sprungNach: Vector3?, sprungVon: Vector3?, sprungBis: number, geh: number, gesteWeg: number?, gesteNach: string?, luftV: number, rutschV: number,
	-- nur Kampfroboter: Gang und Schwünge, die nachlaufen (kn = Kopf, wipp = Nachfedern je Tritt, land = in den Knien nach der Landung, brems = stemmt sich gegen das Tempo)
	psiV: number, neigN: number, neigNV: number, neigR: number, neigRV: number, anteil: number, spanne: number, geht: boolean, wie: number, brems: number, bremsV: number, land: number, landV: number, landW: number, kn: number, knV: number,
	wipp: number, wippV: number, vy: number, trag: number, fuehrt: number, wA: number, wAV: number, wS: number, wSV: number, wurfBis: number, stoff: any, ohne: number, waffe: boolean, fuesse: { Fuss },
}
local function fussNeu(x: number): Fuss
	return { x = x * 0.4, z = x * 0.1, h = 0, k = 0, g = 0, roll = 1, wx = 0, wz = 0, wg = 0, ex = 0, ez = 0, eh = 0, ek = 0, eg = 0, fest = true, sk = 1, sx = 0, sz = 0, sg = 0, sh = 0, sn = 0 }
end
local liste: { Rec } = {}
local offen: { { figur: Model, bis: number, frisch: boolean } } = {}
local springer: Rec? = nil -- der Boss, wenn er gerade springt

-- Gang und Eigenarten je Zombie-Art (Längen in Studs bei Größe 1, Winkel in Bogenmaß; R = rechts, das kaputte Bein)
--   weg + wegTempo × Tempo: Doppelschritt, anteil: so lange steht der Fuß, versatz: wann der linke Fuß dem rechten folgt, stil: 1 = rennt, 0 = geht
--   heb: Fuß anheben, schleif: 1 = Spitze schleift am Boden, tief: Hüfte abgesenkt, sack: Durchsacken auf dem Bein, seit/roll/dreh/nick: Schwanken
--   kopf N/R/W: hängt vor, hängt schief, schlackert; zuck: Rucke je Sekunde; arm/ell: Haltung, runter: greift beim Laufen nach dem Boden, greif: ausgestreckt; hau: Wucht des Schlags; wucht: Aufstampfen
type Gang = {
	weg: number, wegTempo: number, anteilR: number, anteilL: number, versatz: number, stil: number, hebR: number, hebL: number, schleif: number, stand: number, ferse: number, spitze: number,
	tief: number, sackR: number, sackL: number, seit: number, roll: number, gerade: number, dreh: number, nick: number, nicken: number,
	kopfN: number, kopfR: number, kopfW: number, zuck: number, zittern: number, klappern: number, kieferZ: number,
	armR: number, armL: number, ellR: number, ellL: number, pendel: number, pendelEll: number, spreiz: number, runter: number, greif: number, greifR: number, greifEll: number,
	schlag: number, hau: number, hauEll: number, wucht: number, leicht: number,
}
local GANG: { [number | string]: Gang } = {
	-- Schlurfer: zieht das rechte Bein nach, der rechte Arm baumelt, der linke greift
	{
		weg = 2.6, wegTempo = 0.16, anteilR = 0.4, anteilL = 0.62, versatz = 0.44, stil = 0.75, hebR = 0.6, hebL = 1, schleif = 1, stand = 0.3, ferse = 0.3, spitze = 0.5,
		tief = 0.09, sackR = 0.17, sackL = 0.04, seit = 0.12, roll = 0.24, gerade = 0.45, dreh = 0.16, nick = 0.2, nicken = 0.05,
		kopfN = -0.16, kopfR = 0.3, kopfW = 0.13, zuck = 1.1, zittern = 0, klappern = 0, kieferZ = 0.14,
		armR = 0.1, armL = 0.5, ellR = -0.95, ellL = -0.35, pendel = 0.42, pendelEll = 0.25, spreiz = 0.05, runter = 0, greif = 1.0, greifR = 0.6, greifEll = -0.6,
		schlag = 1.75, hau = 1, hauEll = -0.1, wucht = 0, leicht = 1,
	},
	-- Krabbler: gebückt und hektisch, die langen Arme greifen beim Rennen abwechselnd nach dem Boden
	{
		weg = 2.5, wegTempo = 0.13, anteilR = 0.42, anteilL = 0.42, versatz = 0.5, stil = 1, hebR = 0.7, hebL = 0.7, schleif = 0, stand = 0.25, ferse = 0.3, spitze = 0.5,
		tief = 0.26, sackR = 0.05, sackL = 0.05, seit = 0.05, roll = 0.09, gerade = 1, dreh = 0.24, nick = 0.34, nicken = 0.07,
		kopfN = 0.05, kopfR = 0.05, kopfW = 0.12, zuck = 2.6, zittern = 0, klappern = 0.3, kieferZ = 0,
		armR = -0.25, armL = -0.25, ellR = 0.15, ellL = 0.15, pendel = 0.62, pendelEll = 0.5, spreiz = 0.06, runter = 1, greif = 0.45, greifR = 1, greifEll = 0.35,
		schlag = 1.2, hau = 0.8, hauEll = -0.1, wucht = 0, leicht = 1.3,
	},
	-- Koloss: schwer, die Fäuste schwingen tief, jeder Tritt lässt ihn einsacken
	{
		weg = 2.3, wegTempo = 0.2, anteilR = 0.6, anteilL = 0.6, versatz = 0.5, stil = 0.45, hebR = 1.1, hebL = 1.1, schleif = 0, stand = 0.1, ferse = 0.4, spitze = 0.66,
		tief = 0.06, sackR = 0.05, sackL = 0.03, seit = 0.14, roll = 0.15, gerade = 1, dreh = 0.2, nick = 0.14, nicken = 0.03,
		kopfN = -0.06, kopfR = 0.06, kopfW = 0.05, zuck = 0.5, zittern = 0, klappern = 0, kieferZ = 0.05,
		armR = -0.1, armL = -0.1, ellR = -0.6, ellL = -0.6, pendel = 0.4, pendelEll = 0.18, spreiz = 0.1, runter = 0, greif = 0.7, greifR = 1, greifEll = -0.3,
		schlag = 1.7, hau = 1.15, hauEll = -0.1, wucht = 0.45, leicht = 0.45,
	},
	-- Zünder: trippelt zitternd, die Arme weit weg vom Fass
	{
		weg = 1.9, wegTempo = 0.14, anteilR = 0.5, anteilL = 0.56, versatz = 0.48, stil = 0.8, hebR = 0.9, hebL = 1, schleif = 0, stand = 0.08, ferse = 0.3, spitze = 0.5,
		tief = 0.07, sackR = 0.07, sackL = 0.04, seit = 0.13, roll = 0.2, gerade = 0.9, dreh = 0.2, nick = 0.06, nicken = 0.03,
		kopfN = -0.02, kopfR = -0.12, kopfW = 0.12, zuck = 2.2, zittern = 0.02, klappern = 0.18, kieferZ = -0.08,
		armR = 0.55, armL = 0.4, ellR = 0.35, ellL = 0.2, pendel = 0.25, pendelEll = 0.3, spreiz = 0.42, runter = 0, greif = 1.15, greifR = 1, greifEll = -0.2,
		schlag = 1.8, hau = 1, hauEll = -0.1, wucht = 0, leicht = 0.9,
	},
	-- Boss: langsam und wuchtig, der Boden bebt bei jedem Tritt
	boss = {
		weg = 2.2, wegTempo = 0.26, anteilR = 0.66, anteilL = 0.66, versatz = 0.5, stil = 0.2, hebR = 1.5, hebL = 1.5, schleif = 0, stand = 0.12, ferse = 0.4, spitze = 0.66,
		tief = 0.05, sackR = 0.05, sackL = 0.03, seit = 0.17, roll = 0.13, gerade = 1, dreh = 0.2, nick = 0.1, nicken = 0.02,
		kopfN = -0.04, kopfR = 0.04, kopfW = 0.05, zuck = 0.35, zittern = 0, klappern = 0, kieferZ = 0,
		armR = -0.05, armL = -0.05, ellR = -0.45, ellL = -0.45, pendel = 0.34, pendelEll = 0.15, spreiz = 0.12, runter = 0, greif = 0.6, greifR = 1, greifEll = -0.2,
		schlag = 1.75, hau = 1.5, hauEll = -0.15, wucht = 1, leicht = 0.15,
	},
}

-- Was beim Abschuss als Blechteil davonfliegt, das Wichtigste zuerst (auf schwächeren Geräten nur der Anfang der Liste)
local BROCKEN = { "Kuppel", "Bauch", "PanzerL", "PanzerR", "StiefelL", "StiefelR", "Tornister", "SchulterL", "SchulterR", "HandL", "HandR", "BrustL", "BrustR", "SchieneL", "SchieneR", "ArmL", "ArmR", "BeinL", "BeinR", "Brustplatte", "Brustpanzer", "SchienbeinL", "SchienbeinR", "Sockel" }
local BROCKEN_ZOMBIE = { "Schaedel", "Bauch", "Glut", "FussL", "KlaueR", "PlatteL", "FaustL", "FaustR", "UnterarmL", "Kiefer", "SchienbeinR", "AugeR", "PlatteR", "PanzerL", "PanzerR", "Buckel", "Kessel", "FussR", "OberarmR", "BeinL", "Kronreif" }

-- ---------- Figuren anmelden ----------
local function anmelden(figur: Model, frisch: boolean): boolean -- frisch: gerade erst ins Spiel gekommen
	local a = figur:GetAttribute("Bauart")
	local wurzel = figur.PrimaryPart or figur:FindFirstChild("HumanoidRootPart") :: BasePart?
	local soll = figur:GetAttribute("Gelenke")
	if type(a) ~= "string" or not wurzel or type(soll) ~= "number" then return false end
	local g: { [string]: Motor6D } = {}
	local n = 0
	for _, t in figur:GetDescendants() do
		if t:IsA("Motor6D") and t.Name ~= "SkinZug" and t.Name ~= "HutZug" and t.Name ~= "AuraZug" and t.Part0 and t.Part1 then
			g[t.Name] = t
			n += 1
		end
	end
	if n < soll then return false end -- noch nicht alles angekommen
	local hum = figur:FindFirstChildOfClass("Humanoid")
	local augen: { BasePart }, brocken: { BasePart } = {}, {}
	for _, name in { "AugeL", "AugeR" } do
		local t = figur:FindFirstChild(name)
		if t and t:IsA("BasePart") then table.insert(augen, t) end
	end
	for _, name in if a == "zombie" then BROCKEN_ZOMBIE else BROCKEN do
		local t = figur:FindFirstChild(name)
		if t and t:IsA("BasePart") and t.Transparency < 1 then table.insert(brocken, t) end
	end
	local saat = math.random() * 100
	local z = figur:GetAttribute("Art")
	local mass = figur:GetAttribute("Mass")
	table.insert(liste, {
		figur = figur, wurzel = wurzel, hum = hum, s = if type(mass) == "number" then mass else 1, art = a, zart = if (type(z) == "number" or type(z) == "string") and GANG[z] then z else 1, name = figur.Name,
		g = g, augen = augen, brocken = brocken,
		pos = wurzel.Position, v = Vector3.zero, phase = saat, saat = saat, gier = 0, drehTempo = 0,
		boden = nil, bodenY = nil, bodenAb = 0, luft = 0, inLuft = false, fall = 0, tief = 0, rutsch = 0,
		stauch = 0, stauchV = 0, stoss = 0, zuckX = 0, zuckZ = 0, zuckY = 0, zuckXV = 0, zuckZV = 0, zuckYV = 0, hp = if hum then hum.Health else 0,
		ziel = 0, nick = 0, zielBis = 0, blinkAb = os.clock() + 1 + math.random() * 4, blinkt = false,
		rest = 0, neu = true, wegSeit = nil, zerfallen = false, pruefAb = 0,
		schlag = figur:GetAttribute("Schlag"), schlagSeit = -9, hebt = 0, bildAb = 0, geste = nil, gesteSeit = 0, gesteAb = os.clock() + 2 + math.random() * 7, ganz = nil, anzug = 0, gelandet = false,
		vl = Vector3.zero, psi = 0, zurueck = false, ax = 0, axV = 0, az = 0, azV = 0, rx = 0, rz = -1,
		schussVon = nil, schussSeit = -9, schlagAus = 1, schlagHand = if math.random() < 0.5 then 1 else -1,
		gegner = nil, gegnerAb = 0, nahe = 0, blickG = 0, blickN = 0, lang = 3, steigt = if frisch and G.aufstehen then os.clock() else -9, staub = 0, glut = figur:FindFirstChild("Glut") :: BasePart?, puls = 0,
		sprungNach = nil, sprungVon = nil, sprungBis = 0, geh = 0, gesteWeg = nil, gesteNach = nil, luftV = 0, rutschV = 0,
		psiV = 0, neigN = 0, neigNV = 0, neigR = 0, neigRV = 0, anteil = 0.6, spanne = 1, geht = false, wie = 0, brems = 0, bremsV = 0, land = 0, landV = 0, landW = 9, kn = 0, knV = 0,
		ein = nil, einGanz = nil, einKriecht = 0, einZahl = nil, neuDa = frisch,
		wipp = 0, wippV = 0, vy = 0, trag = 0, fuehrt = 1, wA = 0, wAV = 0, wS = 0, wSV = 0, wurfBis = -9, stoff = nil, ohne = 0, waffe = figur:FindFirstChild("Waffe") ~= nil, fuesse = { fussNeu(1), fussNeu(-1) },
	})
	return true
end

local function gekommen(kind: Instance, alt: boolean?)
	if not kind:IsA("Model") then return end
	if kind:GetAttribute("Bauart") ~= nil and anmelden(kind, not alt) then return end
	-- Roblox liefert eine Figur manchmal stückweise: ein paar Sekunden lang wieder nachsehen
	table.insert(offen, { figur = kind, bis = os.clock() + 8, frisch = not alt })
end

function G.von(figur: Model): Rec?
	for _, r in liste do
		if r.figur == figur then return r end
	end
	return nil
end

-- ---------- Ein Bild für eine Figur ----------
local strahl = RaycastParams.new()
strahl.FilterType = Enum.RaycastFilterType.Include
local strahlAb = 0

-- Gangart des Kampfroboters nach Tempo (Studs je Sekunde bei Größe 1): Anteil des Doppelschritts, in dem ein Fuß am Boden steht, und wie weit der Körper in
-- dieser Zeit über ihn hinwegläuft. Langsam: gehen (immer ein Fuß unten), schnell: rennen (lange Schritte mit Flugphase, der Takt bleibt bei gut vier Tritten je Sekunde).
-- gerade: 1 = vorwärts, 0 = seitwärts, −1 = rückwärts; dort sind die Schritte kürzer und schneller.
local function gangart(tempo: number, gerade: number?): (number, number)
	local lang = 0.9 + 0.42 * tempo
	local spanne = min(0.6 * lang, 1.5 + 0.03 * tempo)
	if gerade and gerade < 1 then
		local kurz = 0.24 * max(0, -gerade) + 0.16 * (1 - math.abs(gerade))
		spanne *= 1 - kurz
		lang *= 1 - 0.9 * kurz
	end
	return spanne / lang, spanne
end
G.gangart = gangart
local function weich(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

-- Wert weich zum Ziel führen: läuft sanft an und sanft aus, ohne Überschwingen (w: je größer, desto schneller). Gibt Wert und Tempo zurück.
local function gleiten(x: number, v: number, ziel: number, w: number, dt: number): (number, number)
	local e = exp(-w * dt)
	local d = x - ziel
	local k = (v + w * d) * dt
	return ziel + (d + k) * e, (v - w * k) * e
end

-- Feder um 0, genau gerechnet (gleich bei 30 und bei 144 Bildern je Sekunde): w = wie schnell sie schwingt, z = wie stark sie gedämpft ist
local function feder(x: number, v: number, w: number, z: number, dt: number): (number, number)
	local wd = w * sqrt(1 - z * z)
	local e, c, s = exp(-z * w * dt), cos(wd * dt), sin(wd * dt) / wd
	return e * (x * (c + z * w * s) + v * s), e * (v * (c - z * w * s) - x * w * w * s)
end
-- Dieselbe Feder für viele: Die Faktoren hängen nur von der Bilddauer ab und gelten für alle Kampfroboter eines Bildes
type Kern = { w: number, z: number, dt: number, a: number, b: number, c: number, d: number }
local function kernNeu(w: number, z: number): Kern return { w = w, z = z, dt = 0, a = 1, b = 0, c = 0, d = 1 } end
local function kern(k: Kern, dt: number)
	if k.dt == dt then return end
	local w, z = k.w, k.z
	local wd = w * sqrt(1 - z * z)
	local e, c, s = exp(-z * w * dt), cos(wd * dt), sin(wd * dt) / wd
	k.dt, k.a, k.b, k.c, k.d = dt, e * (c + z * w * s), e * s, -e * w * w * s, e * (c - z * w * s)
end
local KNIE, ZUCK, ANTENNE, KOPF, WIPP = kernNeu(15.5, 0.61), kernNeu(20, 0.75), kernNeu(16.1, 0.28), kernNeu(15, 0.5), kernNeu(21, 0.36)
local FEDERN = { KNIE, ZUCK, ANTENNE, KOPF, WIPP }


-- Bein: Fußgelenk an die Stelle (fx seitlich, tief unter der Hüfte, fz nach hinten) setzen, das Knie zeigt nach vorn.
-- zehen > 0: Ferse hoch, Spitze nach unten; gier, quer: Der Fuß dreht und kippt gegen die Hüfte (Kampfroboter – er bleibt stehen, während sich die Hüfte über ihm dreht)
local function bein(g: { [string]: Motor6D }, seite: string, fx: number, tief: number, fz: number, zehen: number, gier: number, quer: number?)
	local huefte, knie, fuss = g["G_Bein" .. seite], g["G_Knie" .. seite], g["G_Fuss" .. seite]
	if not huefte or not knie or not fuss then return end
	local unten = sqrt(tief * tief + fx * fx)
	local weit = max(0.28, sqrt(unten * unten + fz * fz))
	-- fast gestreckt: weich an die volle Länge heran, sonst schnappt das Knie beim Durchdrücken
	if weit > WEICH_AB then weit = GESTRECKT - (GESTRECKT - WEICH_AB) * exp((WEICH_AB - weit) / (GESTRECKT - WEICH_AB)) end
	local beuge = math.acos(weit / GESTRECKT)
	local zu = atan2(fz, unten)
	local spreiz = atan2(fx, tief)
	huefte.Transform = winkelCF(zu - beuge, 0, -spreiz):Inverse()
	knie.Transform = winkelCF(-2 * beuge, 0, 0)
	fuss.Transform = if quer then (winkelCF(zehen, -gier, spreiz + quer) * winkelCF(-zu - beuge, 0, 0)):Inverse() else winkelCF(zu + beuge - zehen, 0, 0)
end

-- Weg eines Fußes über einen Doppelschritt (u = 0 bis 1, bei 0 setzt er auf): wie weit vorn, wie hoch, wie gekippt (> 0: Ferse hoch)
local function fussWeg(u: number, anteil: number, spanne: number, lauf: number): (number, number, number)
	local vorn = spanne * (0.5 - 0.09 * lauf)
	local ferse, spitze = 0.32 - 0.2 * lauf, 0.62 + 0.13 * lauf
	if u < anteil then
		local k = u / anteil
		return vorn - spanne * k, 0, -ferse * (1 - weich(k / 0.22)) + spitze * weich((k - 0.55) / 0.45)
	end
	local w = (u - anteil) / (1 - anteil)
	-- weiter Bogen nach vorn: startet und endet mit dem Tempo, das der Fuß am Boden hatte (kein Ruck beim Abheben und Aufsetzen)
	local m = -spanne / anteil * (1 - anteil) * 0.42
	local w2, w3 = w * w, w * w * w
	local x = (2 * w3 - 3 * w2 + 1) * (vorn - spanne) + (w3 - 2 * w2 + w) * m + (3 * w2 - 2 * w3) * vorn + (w3 - w2) * m
	local hoch = sin(PI * w ^ 0.7) * (0.2 + 0.26 * lauf) -- am höchsten, solange der Fuß noch hinten ist; unter der Hüfte schwingt er flacher durch
	local kipp = spitze * (1 - weich(w / 0.65)) - ferse * weich((w - 0.5) / 0.5) + lauf * 0.75 * sin(PI * min(1, w * 1.35)) ^ 2
	return x, hoch, kipp
end
G.fussWeg = fussWeg

-- ---------- Gesten ----------
-- Im Stand kratzt sich ein Roboter am Kopf, streckt sich, prüft seine Waffe oder winkt; nach einem Abschuss reißt er die Faust hoch; in der Lobby wird getanzt.
-- Eine Geste legt sich über die Grundhaltung und blendet weich ein und aus. Wer losläuft oder zielt, bricht sie ab (der Jubel läuft weiter).
local GESTEN: { [string]: number } = { winken = 2.2, kratzen = 1.8, strecken = 2.0, pruefen = 2.4, jubel = 1.2, tanz = 3.0,
	-- aus der Gesten-Leiste der Lobby (shared/Gesten.luau)
	verbeugen = 2.0, robo = 4.0, wirbel = 1.9, gitarre = 3.6, salto = 1.5 }
-- Roboter-Tanz: vier Haltungen, zwischen denen er ruckt { linker Arm hoch, linker Ellbogen, rechter Arm hoch, Kopf dreht, Rumpf dreht, Rumpf kippt }
local ROBO = { { 2.5, 0.2, 0, 0.7, 0.4, 0.08 }, { 1.5, -0.1, 1.5, -0.7, -0.5, 0 }, { 0, 0.9, 2.4, 0.7, 0.5, -0.12 }, { 1.4, 0.9, 1.4, 0, 0, 0 } }
local SALTO_AB, SALTO_AUF, SALTO_HOCH = 0.26, 1.06, 3.6 -- Absprung und Landung in Sekunden, Höhe in Studs
local STANDGESTEN = { "winken", "kratzen", "strecken", "pruefen" }
G.GESTEN = GESTEN
G.standgesten = true -- aus für Prüfungen, die eine ruhige Figur brauchen
local GESTE_WEG = 0.2 -- so lange blendet eine abgebrochene Geste aus (Sekunden)
local function gesteSetzen(r: Rec, name: string, t: number)
	if r.geste and (r.gesteWeg or r.geste ~= name) then
		-- mitten in einer anderen Geste: die erst weich beenden, dann kommt die neue
		r.gesteWeg, r.gesteNach = r.gesteWeg or t, name
		return
	end
	r.geste, r.gesteSeit, r.gesteWeg, r.gesteNach = name, t, nil, nil
	r.gesteAb = t + GESTEN[name] + 4 + math.random() * 9
	if name == "salto" then r.stauchV -= 6 end -- in die Knie, dann ab
	r.gelandet = false
end
function G.geste(figur: Model, name: string): boolean
	for _, r in liste do
		if r.figur == figur and GESTEN[name] and r.art ~= "zombie" then
			gesteSetzen(r, name, os.clock())
			return true
		end
	end
	return false
end
local function gestikulieren(r: Rec, t: number, nick: number, roll: number, hoch: number)
	local name = r.geste :: string
	local k = (t - r.gesteSeit) / GESTEN[name]
	local weg = r.gesteWeg
	local ab = if weg then (t - weg) / GESTE_WEG else 0
	if k >= 1 or k < 0 or ab >= 1 then
		local nach = r.gesteNach
		r.geste, r.gesteWeg, r.gesteNach = nil, nil, nil
		if nach then gesteSetzen(r, nach, t) end
		return
	end
	local g, s = r.g, r.s
	local a = min(1, min(k, 1 - k) * 5) -- weich ein und aus
	a = a * a * (3 - 2 * a) * (1 - weich(ab))
	local rumpf, kopf, re, li = g.G_Rumpf, g.G_Kopf, g.G_ArmR, g.G_ArmL
	if not rumpf or not kopf or not re or not li then return end
	local ell = g.G_EllbogenL
	local function beuge(w: number)
		if ell then ell.Transform = ell.Transform:Lerp(winkelCF(w, 0, 0), a) end
	end
	if name == "winken" then
		li.Transform = li.Transform:Lerp(winkelCF(1.5, 0, -0.7 + sin(t * 10) * 0.16), a)
		beuge(0.35 + sin(t * 10 - 0.6) * 0.35)
		kopf.Transform *= winkelCF(0, 0, 0.14 * a)
		rumpf.Transform *= winkelCF(0, 0, -0.06 * a)
	elseif name == "kratzen" then
		li.Transform = li.Transform:Lerp(winkelCF(1.35 + sin(t * 20) * 0.05, -0.6, -0.25), a)
		beuge(0.75 + sin(t * 20) * 0.12)
		kopf.Transform *= winkelCF(-0.12 * a, 0.2 * a, 0.2 * a)
	elseif name == "strecken" then
		li.Transform = li.Transform:Lerp(winkelCF(0.9, 0, -1.25 + sin(t * 8) * 0.05), a)
		beuge(-0.1)
		re.Transform *= winkelCF(-0.35 * a, 0, 0.3 * a)
		rumpf.Transform *= winkelCF(0.16 * a, 0.12 * a, 0)
		kopf.Transform *= winkelCF(0.25 * a, 0, 0)
	elseif name == "pruefen" then
		-- Waffe quer vor den Körper heben, drehen und daran entlangschauen
		re.Transform = re.Transform:Lerp(winkelCF(0.35, 0.7, 0) * winkelCF(0, 0, sin(k * PI * 2) * 0.55), a)
		li.Transform = li.Transform:Lerp(winkelCF(0.25, -0.5, 0), a)
		beuge(0.1)
		kopf.Transform *= winkelCF(-0.25 * a, -0.3 * a, 0)
	elseif name == "jubel" then
		local stoss = math.abs(sin(k * PI * 3))
		li.Transform = li.Transform:Lerp(winkelCF(1.9 + stoss * 0.5, 0, -0.25), a)
		beuge(0.5 - stoss * 0.5)
		rumpf.Transform *= neuCF(0, stoss * 0.12 * a * s, 0) * winkelCF(0.08 * a, 0, 0.05 * a)
		kopf.Transform *= winkelCF(0.14 * a, 0, 0)
	elseif name == "tanz" then
		-- im Takt wippen, Hüfte und Schultern gegeneinander, Arme abwechselnd hoch
		local takt = t * 8.4
		rumpf.Transform = neuCF(sin(takt * 0.5) * 0.12 * a * s, (hoch - math.abs(sin(takt * 0.5)) * 0.12 * a) * s, 0) * winkelCF(nick, sin(takt * 0.5) * 0.42 * a, roll + sin(takt * 0.5) * 0.16 * a)
		li.Transform = li.Transform:Lerp(winkelCF(1.3 + sin(takt * 0.5) * 0.9, 0, -0.5), a)
		beuge(0.3 + cos(takt) * 0.35)
		re.Transform = re.Transform:Lerp(winkelCF(1.3 - sin(takt * 0.5) * 0.9, 0, 0.5), a)
		kopf.Transform *= winkelCF(sin(takt) * 0.12 * a, -sin(takt * 0.5) * 0.3 * a, 0)
	elseif name == "verbeugen" then
		-- Hand vor den Bauch, die andere zur Seite, tief nach vorn
		rumpf.Transform *= winkelCF(-0.85 * a, 0, 0)
		kopf.Transform *= winkelCF(-0.3 * a, 0, 0)
		li.Transform = li.Transform:Lerp(winkelCF(0.3, -0.75, 0), a)
		beuge(0.55)
		re.Transform = re.Transform:Lerp(winkelCF(-0.5, 0, 0.75), a)
	elseif name == "robo" then
		-- ruckt von Haltung zu Haltung: schnell hin, kurz stehen
		local takt = k * GESTEN.robo * 2.6
		local n = math.floor(takt)
		local u = weich((takt - n) * 3.2)
		local v, w = ROBO[n % 4 + 1], ROBO[(n + 1) % 4 + 1]
		local function z(i: number): number return v[i] + (w[i] - v[i]) * u end
		li.Transform = li.Transform:Lerp(winkelCF(z(1), 0, -0.1), a)
		beuge(z(2))
		re.Transform = re.Transform:Lerp(winkelCF(z(3), 0, 0.1), a)
		kopf.Transform *= winkelCF(0, z(4) * a, 0)
		rumpf.Transform *= winkelCF(0, z(5) * a, z(6) * a)
	elseif name == "wirbel" then
		-- dreht sich um sich selbst: langsam an, schnell, langsam aus; Arme zur Seite
		local w = weich(k) * ZWEIPI * 4
		if weg then w += (math.floor(w / ZWEIPI + 0.5) * ZWEIPI - w) * weich(ab) end -- abgebrochen: auf kürzestem Weg wieder nach vorn
		r.ganz = winkelCF(0, w, 0)
		li.Transform = li.Transform:Lerp(winkelCF(0.5, 0, -1.35), a)
		beuge(0)
		re.Transform = re.Transform:Lerp(winkelCF(0.5, 0, 1.35), a)
		kopf.Transform *= winkelCF(0.12 * a, 0, 0)
	elseif name == "gitarre" then
		-- linke Hand am Hals der Gitarre, die rechte schlägt an; der Kopf nickt im Takt
		local takt = t * 7.5
		rumpf.Transform *= winkelCF((0.2 + sin(takt) * 0.1) * a, sin(takt * 0.5) * 0.18 * a, -0.14 * a)
		li.Transform = li.Transform:Lerp(winkelCF(0.75, 0.25, -0.85 + sin(takt * 0.5) * 0.12), a)
		beuge(0.75)
		re.Transform = re.Transform:Lerp(winkelCF(-0.15 + sin(takt * 3) * 0.28, 0.65, 0.05), a)
		kopf.Transform *= winkelCF((-0.05 - math.abs(sin(takt * 0.5)) * 0.38) * a, 0, 0)
	elseif name == "salto" then
		local sek = t - r.gesteSeit
		local u = clamp((sek - SALTO_AB) / (SALTO_AUF - SALTO_AB), 0, 1)
		local w = weich(u) * ZWEIPI -- rückwärts: das Gesicht geht zuerst nach oben
		local h = 4 * u * (1 - u) * SALTO_HOCH
		if weg then
			w += (math.floor(w / ZWEIPI + 0.5) * ZWEIPI - w) * weich(ab)
			h *= 1 - weich(ab)
		end
		r.ganz = neuCF(0, h * s, 0) * winkelCF(w, 0, 0)
		r.anzug = sin(PI * u) * (if weg then 1 - weich(ab) else 1)
		-- Arme schwingen hoch und gehen beim Drehen an die Knie
		local schwung = if sek < SALTO_AB then -0.7 * weich(sek / SALTO_AB) else 2.3 * weich(u * 5) * (1 - weich((u - 0.2) * 3)) + 0.7 * r.anzug
		li.Transform = li.Transform:Lerp(winkelCF(schwung, 0, -0.15), a)
		re.Transform = re.Transform:Lerp(winkelCF(schwung, 0, 0.15), a)
		beuge(0.1)
		if u >= 1 and not r.gelandet then
			r.gelandet = true
			r.stauchV -= 7
		end
	end
end
-- Der ganze Körper dreht sich oder hebt ab (Wirbel, Salto): Rumpf und Hüfte hängen einzeln an der Wurzel, beide bekommen dieselbe Bewegung.
-- Die Wurzel selbst bleibt stehen, und mit ihr die Trefferzonen.
local function allesDrehen(g: { [string]: Motor6D }, wie: CFrame)
	for _, name in { "G_Rumpf", "G_Becken" } do
		local j = g[name]
		if j then j.Transform = j.C0:Inverse() * wie * j.C0 * j.Transform end
	end
end

local FERSE, SPITZE, SOHLE = 0.3, 0.5, 0.345 -- Stiefel: so weit liegen Ferse und Spitze vor und hinter dem Fußgelenk, so tief die Sohle darunter
-- Abrollen: Der Fuß kippt um seine Spitze (Ferse hoch) oder um die Ferse (Spitze hoch), das Fußgelenk geht mit: so weit nach vorn, so weit hoch.
-- schleift: 1 = die Spitze bleibt auch beim Vorschwingen am Boden
local function abrollen(kipp: number, u: number, anteil: number, ferse: number, spitze: number, schleift: number): (number, number)
	local ck, sk = cos(kipp), sin(kipp)
	local vor, auf = 0, 0
	if kipp > 0 then
		vor, auf = -spitze * ck + SOHLE * sk + spitze, spitze * sk + SOHLE * ck - SOHLE
	else
		vor, auf = ferse * ck + SOHLE * sk - ferse, -ferse * sk + SOHLE * ck - SOHLE
	end
	if u >= anteil then
		-- in der Luft zählt nur noch das Anheben, das Abrollen läuft weich aus
		local rest = 1 - weich((u - anteil) / (1 - anteil) * 2)
		local landet = weich(((u - anteil) / (1 - anteil) - 0.6) / 0.4)
		local k = max(rest, landet, schleift)
		vor *= k
		auf *= k
	end
	return vor, auf
end
-- Weg eines Fußes des Kampfroboters über einen Doppelschritt (u = 0 bis 1, bei 0 setzt er auf): aufsetzen, einsinken lassen, abstoßen, Ferse hoch, Knie nach vorn, ausgreifen.
-- Gibt zurück: wie weit vorn, wie hoch, wie gekippt (> 0: Ferse hoch), wie viel vom Abrollen über Ferse und Spitze gilt
local function trittWeg(u: number, anteil: number, spanne: number, lauf: number, sprint: number): (number, number, number, number)
	local vorn = spanne * (0.5 - 0.14 * lauf - 0.06 * sprint)
	local ferse, spitze = 0.34 - 0.2 * lauf, 0.6 + 0.28 * lauf
	if u < anteil then
		local k = u / anteil
		return vorn - spanne * k, 0, -ferse * (1 - weich(k / 0.25)) + spitze * weich((k - 0.45) / 0.55), 1
	end
	local w = (u - anteil) / (1 - anteil)
	-- Bogen nach vorn: geht mit dem Tempo los, das der Fuß am Boden hatte, greift vorn aus und zieht zum Aufsetzen schon wieder zurück
	local m = -spanne / anteil * (1 - anteil)
	local w2, w3 = w * w, w * w * w
	local x = (2 * w3 - 3 * w2 + 1) * (vorn - spanne) + (w3 - 2 * w2 + w) * m * 0.3 + (3 * w2 - 2 * w3) * vorn + (w3 - w2) * m * 0.3
	local h = sin(PI * w ^ (0.62 + 0.13 * lauf)) * (0.2 + 0.42 * lauf + 0.2 * sprint)
	local s = sin(PI * min(1, w * 1.45))
	local kipp = spitze * (1 - weich(w / 0.7)) + lauf * (0.55 + 0.2 * sprint) * s * s - ferse * weich((w - 0.6) / 0.4)
	return x, h, kipp, max(1 - weich(w * 2.2), weich((w - 0.62) / 0.38))
end
G.trittWeg = trittWeg

-- Haltung der Beine in der Luft, vier Stützstellen: Absprung, Aufstieg, Scheitel, kurz vor dem Boden. { vorn, hoch, Ferse hoch } für Führungsbein und Sprungbein, im Lauf und im Stand
local SPRUNG = {
	lauf = { { { 0.5, 0.6, 0.35 }, { 0.78, 0.66, -0.05 }, { 0.72, 0.44, -0.15 }, { 0.46, -0.1, -0.1 } }, { { -0.85, -0.06, 0.95 }, { -0.95, 0.46, 1.25 }, { -0.62, 0.58, 1.0 }, { -0.12, 0.26, 0.35 } } },
	stand = { { { 0.02, -0.24, 0.8 }, { 0.26, 0.44, 0.45 }, { 0.46, 0.92, 0.1 }, { 0.2, -0.06, 0 } }, { { -0.12, -0.24, 0.9 }, { -0.16, 0.34, 1.0 }, { -0.08, 0.74, 0.8 }, { -0.12, -0.02, 0.15 } } },
}
-- Stützstelle zum Tempo nach oben (1 = Absprung, 0 = Scheitel, −1 = Landung nach einem gewöhnlichen Sprung)
local ABSPRUNG = 26.9
local function stelle(q: number): (number, number)
	if q >= 0.4 then return 1, clamp((1 - q) / 0.6, 0, 1) elseif q >= -0.2 then return 2, (0.4 - q) / 0.6 end
	return 3, clamp((-0.2 - q) / 0.8, 0, 1)
end

-- Wo stehen die Füße in diesem Bild? Drei Arten: gehen (Weg aus dem Takt), stehen (nachsetzen, wenn der Körper weg ist) und Luft.
local function fuesseSetzen(r: Rec, t: number, dt: number, tempo: number, lx: number, lz: number, lauf: number, sprint: number, zurueck: number)
	local s = r.s
	local px, pz, gier, psi = r.pos.X, r.pos.Z, r.gier, r.psi
	local cg, sg, cp, sp = cos(gier), sin(gier), cos(psi), sin(psi)
	local rx, rz, brems = r.rx, r.rz, r.brems
	local wie = if r.inLuft then 3 elseif r.geht then 1 else 2
	local wechsel, frisch = wie ~= r.wie, r.wie == 0
	r.wie = wie
	local eins, zwei = r.fuesse[1], r.fuesse[2]
	local gerade = -(rx * sp + rz * cp) -- 1: läuft dorthin, wohin die Füße zeigen, −1: rückwärts
	local uR = r.phase / ZWEIPI % 1
	local ab, abSchnell = exp(-dt * 13), exp(-dt * 26)
	local vornR = (eins.x - zwei.x) * rx + (eins.z - zwei.z) * rz > 0
	local n, kn = 1, 0
	if wie == 3 then n, kn = stelle(r.vy / ABSPRUNG) end
	for i = 1, 2 do
		local x = if i == 1 then 1 else -1
		local f = if i == 1 then eins else zwei
		-- wo er im letzten Bild war: am Boden in der Welt, in der Luft am Körper
		local ax, az, ag, ah, ak = f.x, f.z, f.g, f.h, f.k
		if wie ~= 3 and not frisch then
			local dx, dz = (f.wx - px) / s, (f.wz - pz) / s
			if dx * dx + dz * dz < 9 then
				ax, az = dx * cg - dz * sg, dx * sg + dz * cg
				ag = (f.wg - gier + PI) % ZWEIPI - PI
			end
		end
		if wie == 1 then
			local breit = BEIN.x * (1 - 0.45 * lauf * math.abs(gerade))
			local u = if i == 1 then uR else (uR + 0.5) % 1
			local weg, h, k, roll = trittWeg(u, r.anteil, r.spanne, lauf, sprint)
			if gerade < 0.99 then
				k *= if gerade > 0 then 0.25 + 0.75 * gerade else 0.25 + 0.5 * gerade
				h *= if gerade > 0 then 0.8 + 0.2 * gerade else 0.8
			end
			local bx = x * breit * cp + rx * weg
			local bz = zurueck - x * breit * sp + rz * weg
			if frisch then
				f.ex, f.ez, f.eh, f.ek, f.eg = 0, 0, 0, 0, 0
			elseif wechsel or u < r.anteil and (f.fest or ah < 0.04) then
				-- eben noch gestanden oder geflogen: von dort aus weiter. Am Boden: genau dort bleiben
				f.ex, f.ez, f.eg = ax - bx, az - bz, ag - psi
				if wechsel then f.eh, f.ek = ah - h, ak - k end
				local e = sqrt(f.ex * f.ex + f.ez * f.ez)
				if e > 0.7 and not wechsel and (ax - x * breit) ^ 2 + (az - zurueck) ^ 2 > 1.2 then f.ex, f.ez, f.eh = f.ex * 0.7 / e, f.ez * 0.7 / e, min(0.25, f.eh + dt * 9) end -- so weit reicht das Bein nicht: abheben und nachziehen
			else
				f.ex *= ab
				f.ez *= ab
				f.eg *= ab
			end
			f.eh *= abSchnell
			f.ek *= abSchnell
			f.fest = u < r.anteil
			f.x, f.z, f.g, f.h, f.k = bx + f.ex, bz + f.ez, psi + f.eg, max(0, h + f.eh), k + f.ek
			f.roll += (roll - f.roll) * (1 - abSchnell * abSchnell)
		elseif wie == 2 then
			-- Stand: leicht versetzt, breiter nach einer Landung; beim Bremsen stemmt sich ein Fuß weit voraus gegen das Tempo
			local vorn = (i == 1) == vornR
			local halt = brems * (if vorn then 0.62 else 0.05)
			local zx = x * (0.4 + 0.1 * r.land) + rx * halt + lx * 0.05
			local zz = (if i == 1 then 0.1 else -0.12) + rz * halt + lz * 0.05
			local zk = if vorn then -0.32 * brems else 0.35 * brems
			if frisch then ax, az, ag, ah, ak, f.fest = zx, zz, 0, 0, 0, true elseif wechsel then
				f.fest = ah < 0.05
				if not f.fest then f.sk, f.sx, f.sz, f.sg, f.sh, f.sn = 0, f.wx, f.wz, f.wg, ah, ak end
			end
			local dx, dz = zx - ax, zz - az
			local weit = sqrt(dx * dx + dz * dz)
			if f.fest then
				local anderer = if i == 1 then zwei else eins
				if (weit > 0.2 or math.abs(ag) > 0.45) and (anderer.fest or weit > 0.8) and (brems < 0.25 or not vorn) then
					f.fest, f.sk, f.sx, f.sz, f.sg, f.sh, f.sn = false, 0, f.wx, f.wz, f.wg, ah, ak
				else
					-- steht; beim Bremsen rutscht er noch ein Stück mit
					local rutscht = 3.4 * brems * dt
					f.x, f.z, f.g, f.h, f.k = ax + rx * rutscht, az + rz * rutscht, ag, ah * abSchnell, zk + (ak - zk) * ab
				end
			end
			if not f.fest then
				f.sk = min(1, f.sk + dt / 0.2)
				local w = weich(f.sk)
				local qx, qz = (f.sx - px) / s, (f.sz - pz) / s
				qx, qz = qx * cg - qz * sg, qx * sg + qz * cg
				local qg = (f.sg - gier + PI) % ZWEIPI - PI
				local hub = sin(PI * f.sk)
				f.x, f.z, f.g = qx + (zx - qx) * w, qz + (zz - qz) * w, qg * (1 - w)
				f.h, f.k = f.sh * (1 - w) + hub * (0.12 + 0.2 * min(1, weit)), f.sn * (1 - w) + zk * w + hub * 0.4 * min(1, weit * 2)
				if f.sk >= 1 then f.fest = true end
			end
			f.roll += (1 - f.roll) * (1 - ab)
		else
			-- Luft: Führungsbein und Sprungbein nehmen ihre Haltungen ein, im Lauf weit, im Stand gerade hoch
			local wer = if x == r.fuehrt then 1 else 2
			local la, st = SPRUNG.lauf[wer], SPRUNG.stand[wer]
			local a, b, c, d = la[n], la[n + 1], st[n], st[n + 1]
			local m = clamp((tempo - 3) / 11, 0, 1)
			local vor = a[1] + (b[1] - a[1]) * kn
			local vorS = c[1] + (d[1] - c[1]) * kn
			local h = (a[2] + (b[2] - a[2]) * kn) * m + (c[2] + (d[2] - c[2]) * kn) * (1 - m)
			local k = (a[3] + (b[3] - a[3]) * kn) * m + (c[3] + (d[3] - c[3]) * kn) * (1 - m)
			if gerade < 0 then
				vor *= 1 + 0.25 * gerade
				k *= 1 + 0.6 * gerade
			end
			local fallt = clamp(-r.vy / ABSPRUNG - 0.75, 0, 1)
			if fallt > 0 and (r.boden or 9) > STEHT + 3 then
				-- langer Fall: Die Beine suchen den Boden
				vorS += sin(t * 12 + x * 1.5) * 0.3 * fallt
				h += (0.2 + cos(t * 12 + x * 1.5) * 0.16) * fallt
			end
			local breit = BEIN.x + 0.08 * (1 - m)
			local zx = x * breit * cp + rx * vor * m
			local zz = -x * breit * sp + rz * vor * m - vorS * (1 - m)
			local w = 1 - exp(-dt * 19)
			f.fest = false
			f.x, f.z, f.g, f.k = ax + (zx - ax) * w, az + (zz - az) * w, ag + (psi - ag) * w, ak + (k - ak) * w
			f.roll *= 1 - w
			f.h = max(ah + (h - ah) * w, STEHT - (r.boden or 9) + math.abs(sin(f.k)) * 0.4 * (1 - f.roll)) -- nie durch den Boden, auch nicht mit der gekippten Spitze
		end
		f.wx, f.wz, f.wg = px + (f.x * cg + f.z * sg) * s, pz + (f.z * cg - f.x * sg) * s, gier + f.g
	end
end

local function roboterStellen(r: Rec, t: number, dt: number, lx: number, ly: number, lz: number, tempo: number, schub: Vector3)
	local g, s = r.g, r.s
	local rutsch, luft = r.rutsch, r.luft
	local unten = 1 - luft
	local geh = r.geh * unten * (1 - rutsch)
	local renn, sprint = weich((tempo - 3) / 8), weich((tempo - 17) / 4.5)
	local lauf = renn * geh -- 0 = gehen, 1 = rennen
	local ruhe = 1 - r.geh
	local rz = r.rz
	local ph = r.phase
	local anteil = r.anteil
	local uR = ph / ZWEIPI % 1
	local atem = sin(t * 1.9 + r.saat) * ruhe
	local land, brems = r.land, r.brems
	local waffe = r.waffe
	local mitRichtung = clamp(-rz, -1, 1) -- 1 = vorwärts, −1 = rückwärts

	-- Hüfte: Beim Rennen sinkt sie ein, solange ein Fuß trägt, und fliegt zwischen den Tritten; beim Gehen geht sie über dem Standbein hoch.
	-- Sie wandert über das Standbein, dreht mit dem vorderen Bein vor und hängt zur freien Seite durch.
	local mitte = ZWEIPI * (uR - anteil / 2) -- 0, wenn der Körper genau über dem rechten Fuß ist
	local cm = cos(mitte)
	local a2 = min(0.98, 2 * anteil)
	local q = 2 * uR % 1
	local flug = 0.07 + 0.12 * clamp((tempo - 8) / 14, 0, 1)
	local hub = 0
	if q < a2 then
		q /= a2
		hub = -min(0.15, flug * 1.4 * a2 / (1.001 - a2)) * sin(PI * (q + 0.2 * q * (1 - q)))
	else
		q = (q - a2) / (1 - a2)
		hub = flug * 4 * q * (1 - q)
	end
	local wippe = hub * lauf + (2 * cm * cm - 1) * 0.045 * (geh - lauf)
	local seitlich = 1 - math.abs(rz) -- seitwärts: tiefer und breiter
	local eng = 1 - 0.85 * clamp(r.tief * 2, 0, 1) -- geduckt ist unter der Hüfte kaum Platz: dort sinkt und hebt sie sich fast nicht mehr
	local by = (wippe - (0.05 + 0.05 * geh + lauf * (0.1 + 0.05 * sprint + 0.08 * seitlich)) * unten + r.stauch * 0.9 - land * 0.27 - brems * 0.15 * unten) * eng + atem * 0.012
	local dreh = cos(ph) * (0.14 * geh + 0.1 * lauf + 0.09 * sprint * geh) * (if rz > 0 then 1 - 1.7 * rz else 1) -- rechtes Bein vorn: rechte Hüfte vorn
	local psi = r.psi * (1 - luft * 0.5) - clamp(r.drehTempo * 0.05, -0.35, 0.35) * unten
	local kipp = cos(mitte - 0.25) * (0.05 * geh + 0.045 * lauf)
	local seit = cm * (0.08 * (geh - lauf) + 0.045 * lauf) + sin(t * 0.7 + r.saat) * 0.045 * ruhe * unten

	-- Neigung: in die Laufrichtung, beim Anlaufen stärker, beim Bremsen zurück, in Kurven zur Seite. Hüfte und Füße weichen dabei nach hinten aus,
	-- damit der sichtbare Kopf in seiner Trefferzone bleibt.
	r.neigN, r.neigNV = gleiten(r.neigN, r.neigNV, clamp(lz * 0.0125 + clamp(schub.Z * 0.02, -0.13, 0.24) - r.rz * brems * 0.2, -0.38, 0.36), 13, dt)
	r.neigR, r.neigRV = gleiten(r.neigR, r.neigRV, clamp(-lx * 0.009 - clamp(schub.X * 0.02, -0.14, 0.14) + clamp(r.drehTempo * 0.016 * min(1, tempo / 12), -0.12, 0.12), -0.24, 0.24), 13, dt)
	local nickB = r.neigN * (1 - rutsch) + rutsch * 0.16 - r.tief * 0.22 * (1 - rutsch) - land * 0.32
	local nick = nickB
	if luft > 0.01 then
		-- Absprung gestreckt, am Scheitel zusammengezogen, vor dem Boden wieder auf
		local n, k = stelle(r.vy / ABSPRUNG)
		local von, bis = if n == 1 then 0.06 elseif n == 2 then -0.1 else -0.24, if n == 1 then -0.1 elseif n == 2 then -0.24 else -0.08
		nick += (von + (bis - von) * k + lz * 0.006 - nick) * luft
		dreh -= r.fuehrt * -0.24 * luft * clamp(tempo / 14, 0, 1)
	end
	r.kn, r.knV = KOPF.a * (r.kn - nick) + KOPF.b * r.knV + nick, KOPF.c * (r.kn - nick) + KOPF.d * r.knV
	nick += r.zuckX + r.wipp * 0.35
	local roll = r.neigR + r.zuckZ - kipp * 0.6
	local gegen = if waffe then 1.15 else 1.3
	local gierR = psi * 0.22 - dreh * gegen
	local zurueck = -nick * 0.75
	local becken = winkelCF(nick * 0.45, psi + dreh, kipp) + Vector3.new(seit, by, zurueck - rutsch * 0.1)
	if g.G_Becken then g.G_Becken.Transform = if s == 1 then becken else neuCF(becken.Position * s) * becken.Rotation end
	local hoch = by + 0.05 + atem * 0.035 + r.stauch * 0.2 - r.tief * 0.12
	-- Granate: Der linke Arm geht hoch hinter den Kopf und schnellt dann nach vorn, die Schulter dreht mit. aus und vor gehen weich auf und zu, darum springt nichts.
	local wirft = t < r.wurfBis
	r.wA, r.wAV = gleiten(r.wA, r.wAV, if not wirft and r.figur:GetAttribute("Ausholen") ~= nil then 1 else 0, if wirft then 30 else 12, dt)
	r.wS, r.wSV = gleiten(r.wS, r.wSV, if wirft then 1 else 0, if wirft then 26 else 9, dt)
	local aus, nachVorn = r.wA, r.wS
	local wurf = min(1, aus + nachVorn)
	if wurf < 0.002 then aus, nachVorn, wurf = 0, 0, 0 end
	local rumpf = g.G_Rumpf
	if rumpf then rumpf.Transform = winkelCF(nick + 0.07 * aus - 0.13 * nachVorn, gierR + 0.36 * aus - 0.42 * nachVorn, roll + 0.05 * aus) + Vector3.new(seit * 0.8 * s, hoch * s, zurueck * s) end
	-- Kopf: schaut dorthin, wohin er zielt, kommt aber einen Augenblick später an als der Rumpf und nickt bei jedem Tritt; im Stand sieht er sich um
	local kopf = g.G_Kopf
	if kopf then
		local um = sin(t * 0.55 + r.saat) * sin(t * 0.23 + r.saat * 2) * 0.4 * ruhe * (if t < r.zielBis then 0 else 1)
		kopf.Transform = winkelCF(clamp(r.nick * 0.7 - r.kn * 0.85 + r.wipp * 0.7, -0.5, 0.5), um - gierR * 0.9 + clamp(r.drehTempo * 0.05, -0.35, 0.35), -roll * 0.7) + Vector3.new(0, (r.stauch * 0.35 - wippe * 0.6) * s, 0)
	end
	if g.G_Antenne then g.G_Antenne.Transform = winkelCF(-r.ax, 0, -r.az) end

	-- Arme: schwingen gegen die Beine, mit Verzug und mit Halt an den Umkehrpunkten. Ohne Waffe pumpen beide; in der Luft gehen sie hoch und zur Seite.
	local c = cos(ph - 0.4)
	local schwung = c * (1.4 - 0.4 * c * c) * mitRichtung -- 1: linker Arm vorn
	local weit = 0.32 * geh + 0.36 * lauf + 0.2 * sprint * geh
	local luftV, luftZ, luftG = 0, 0, 0 -- Arme hoch, zur Seite, gegeneinander
	if luft > 0.01 then
		local n, k = stelle(r.vy / ABSPRUNG)
		local m = clamp(tempo / 14, 0, 1)
		local v1, v2 = if n == 1 then 0.9 elseif n == 2 then 1.1 else 0.75, if n == 1 then 1.1 elseif n == 2 then 0.75 else 0.5
		local z1, z2 = if n == 1 then 0.15 elseif n == 2 then 0.45 else 0.85, if n == 1 then 0.45 elseif n == 2 then 0.85 else 0.75
		luftV, luftZ = (v1 + (v2 - v1) * k) * (1 - 0.45 * m), z1 + (z2 - z1) * k
		luftG = r.fuehrt * 0.75 * m * (1 - 0.5 * clamp(-r.vy / ABSPRUNG, 0, 1))
	end
	local schleppt = r.wipp * 0.9 + clamp(schub.Z * 0.016, -0.22, 0.22)
	local re, li, ell = g.G_ArmR, g.G_ArmL, g.G_EllbogenL
	if re then
		if waffe then
			-- rechter Arm trägt die Waffe: bleibt trotz Drehung der Schultern nach vorn gerichtet, folgt dem Ziel, ruckt beim Schuss hoch und zurück.
			-- Im Sprint ohne Schuss senkt er sie schräg vor den Körper.
			local trag = r.trag * unten * (1 - rutsch) -- beim Rutschen zeigt sie nach vorn
			re.Transform = winkelCF(r.nick - nick + r.stoss * 0.3 + (r.wipp * 0.35 - schwung * 0.05 * geh) * (1 - 0.6 * r.trag) - trag * (0.3 + schwung * 0.16) + atem * 0.03, -gierR * (0.85 - 0.3 * trag) + dreh * 0.1 + trag * 0.42, -roll * 0.3)
				+ Vector3.new(0, wippe * -0.35 * s, r.stoss * 0.2 * s)
		else
			local v = -nick - schwung * weit - 0.18 * geh - 0.2 * ruhe * unten + schleppt * unten + atem * 0.03 + rutsch * 0.4
			re.Transform = winkelCF(v + (luftV - luftG - v) * luft, -schwung * 0.22 * lauf, 0.07 + luftZ * luft + 0.35 * land + 0.25 * brems + rutsch * 0.4 - roll * 0.5)
		end
	end
	if li then
		local v = -nick + schwung * weit - 0.14 * lauf + atem * 0.04 + rutsch * 0.5 + schleppt * unten
		local x, y, z = v + ((luftV + luftG) * (if waffe then 0.85 else 1) - v) * luft, -schwung * 0.22 * lauf, -(0.07 + luftZ * luft + 0.35 * land + 0.25 * brems + rutsch * 0.4) - roll * 0.5
		if wurf > 0 then
			local a = aus / (aus + nachVorn) -- 1 = ganz ausgeholt, 0 = Arm ganz vorn
			x += (2.55 * a + 1.55 * (1 - a) - nick - x) * wurf
			y += (0.1 * a + 0.3 * (1 - a) - y) * wurf
			z += (-0.3 * a - 0.02 * (1 - a) - z) * wurf
		end
		li.Transform = winkelCF(x, y, z)
	end
	if ell then
		local v = -0.8 * (1 - geh) + geh * (-0.55 + 0.62 * renn) + (0.12 + 0.34 * cos(ph - 0.75) * mitRichtung) * lauf + r.wipp * 1.2
		local w = v * (1 - rutsch) + (0.25 - v) * luft
		if wurf > 0 then
			local a = aus / (aus + nachVorn)
			w += (-0.15 * a - 1.15 * (1 - a) - w) * wurf
		end
		ell.Transform = winkelCF(w, 0, 0)
	end
	r.ganz, r.anzug = nil, 0
	if r.geste then gestikulieren(r, t, nick, roll, hoch) end
	local anzug = r.anzug

	-- Beine: Die Füße gehen ihren Weg im Raum der Wurzel, die Hüfte darüber bewegt sich frei – das Knie gleicht aus
	fuesseSetzen(r, t, dt, tempo, lx, lz, renn, sprint, zurueck * 0.5 * r.geh)
	local boden = -(1.94 + BEIN.huefte) + r.tief -- Fußgelenk bei flachem Fuß, von der Hüfte aus gemessen
	local platz = clamp((-boden - 0.36) / 0.6, 0.15, 1) -- geduckt bleibt wenig Platz unter der Hüfte: Füße flacher heben
	for i = 1, 2 do
		local x = if i == 1 then 1 else -1
		local f = r.fuesse[i]
		local kippF, gf = f.k * (0.45 + 0.55 * eng), f.g
		-- Abrollen: Der Fuß kippt um seine Spitze oder um die Ferse, das Fußgelenk geht mit
		local ck, sk = cos(kippF), sin(kippF)
		local vor, auf = 0, 0
		if kippF > 0 then
			vor, auf = SPITZE - SPITZE * ck + SOHLE * sk, SPITZE * sk + SOHLE * ck - SOHLE
		else
			vor, auf = FERSE * ck + SOHLE * sk - FERSE, -FERSE * sk + SOHLE * ck - SOHLE
		end
		vor *= f.roll
		local fx, fy, fz = f.x - sin(gf) * vor, boden + f.h * platz + auf * f.roll, f.z - cos(gf) * vor
		if rutsch > 0.01 then
			-- Rutschen: ein Bein weit nach vorn gestreckt, das andere angewinkelt
			fx += (x * BEIN.x - fx) * rutsch
			fy += (-0.36 - fy) * rutsch
			fz += ((if i == 1 then -0.8 else -0.25) - fz) * rutsch
			kippF += (-0.5 - kippF) * rutsch
		end
		if anzug > 0.01 then
			-- Salto: Knie an die Brust
			fy += (-0.5 - fy) * anzug
			fz += (-0.35 - fz) * anzug
			kippF += (0.5 - kippF) * anzug
		end
		local p = becken:PointToObjectSpace(Vector3.new(fx, fy, fz))
		bein(g, if i == 1 then "R" else "L", p.X - x * BEIN.x, -p.Y, p.Z, kippF + nick * 0.45, clamp(gf - psi - dreh, -0.8, 0.8), kipp)
	end
	if r.ganz then allesDrehen(g, r.ganz) end
end

-- ---------- Zombies ----------
-- Schritt eines Zombies nach Tempo: Weg eines Doppelschritts und je Bein der Anteil, in dem es am Boden steht. Der Anteil ist so begrenzt, dass das Bein die
-- Strecke auch erreicht (SPANNE) – deshalb rutscht der stehende Fuß nicht, egal wie schnell der Server die Figur schiebt.
local SPANNE = 1.62
local function zombieGang(z: Gang, tempo: number): (number, number, number)
	local lang = z.weg + z.wegTempo * tempo
	local a = weich((tempo - 1.5) / 7)
	local grenze = SPANNE / lang
	return lang, min(z.anteilR * (1 - 0.35 * a), grenze), min(z.anteilL * (1 - 0.35 * a), grenze)
end
G.zombieGang = function(art: number | string, tempo: number): (number, number, number) return zombieGang(GANG[art], tempo) end

-- Zucken aus kaputten Leitungen: aus der Zeit gewürfelt (−1 bis 1), jeder Ruck geht weich an und aus
local function zuckung(x: number): number
	local n = math.floor(x)
	local w = sin(n * 127.1 + 311.7) * 43758.547
	w = (w - math.floor(w)) * 2 - 1
	if math.abs(w) < 0.45 then return 0 end -- meistens ist Ruhe
	return w * sin(PI * min(1, (x - n) * 2.4))
end

local AUFSTEHEN = 0.95 -- so lange gräbt sich ein neuer Zombie aus dem Boden (Sekunden)
local function zombieStellen(r: Rec, t: number, ly: number, tempo: number, hub: Vector3?, nah: boolean)
	local g, s = r.g, r.s
	local z = GANG[r.zart]
	local geh = r.geh * (1 - r.luft)
	local lauf = weich((tempo - 2) / 8) * geh
	local ruhe = 1 - r.geh
	local rx, rz = r.rx, r.rz
	local _, aR, aL = zombieGang(z, tempo)
	local lang = r.lang
	local ph = r.phase
	local uR = ph / ZWEIPI % 1
	local uL = (uR + z.versatz) % 1
	local cR, cL = cos(ZWEIPI * (uR - aR / 2)), cos(ZWEIPI * (uL - aL / 2)) -- 1, wenn der Körper genau über diesem Fuß ist
	local bR, bL = max(0, cR) * cR * geh, max(0, cL) * cL * geh
	local nahe = r.nahe
	local saat = r.saat

	-- Schlag: Der Server zählt „Schlag“ hoch, wenn er trifft. „hoch“ = Arme oben, „hau“ = heruntergeschlagen.
	local nr = r.figur:GetAttribute("Schlag")
	if nr ~= r.schlag then
		r.schlag, r.schlagSeit, r.schlagAus = nr, t, 1
		if r.hebt > 0.3 then r.schlagSeit, r.schlagAus, r.hebt = t - 0.1, r.hebt * 1.25, 0 end -- hatte schon ausgeholt
	end
	local her = t - r.schlagSeit
	local hoch, hau = 0, 0
	if her < 0.7 then
		local k = clamp((her - 0.1) / 0.12, 0, 1)
		hoch = r.schlagAus * weich(her / 0.1) * (1 - k * k)
		hau = k * k * (1 - weich((her - 0.27) / 0.43))
	end
	-- Boss: hebt die Arme und bäumt sich auf, solange der Warnkreis läuft; am Ende zittert er vor Spannung
	local vergangen = clamp(t - r.bildAb, 0, 0.2)
	r.bildAb = t
	r.hebt += ((if r.figur:GetAttribute("Holt") == true then 1 else 0) - r.hebt) * (1 - exp(-vergangen * 6))
	if r.hebt > 0.01 then hoch = max(hoch, r.hebt * 1.25 + sin(t * 41) * 0.03 * r.hebt) end
	-- klettert gerade herein (ZmEinbruch.luau): den Körper bewegt r.einGanz, hier kommen nur Arme und Beine dazu
	local kriecht, einU = 0, 0
	local ein = r.ein
	if ein then
		kriecht, einU = r.einKriecht, ein.u
		if ein.art == "gully" then
			-- greift über den Rand, drückt sich hoch
			hoch = max(hoch, 1.25 * (1 - weich((einU - 0.4) / 0.25)))
			hau = max(hau, 0.8 * weich((einU - 0.45) / 0.15) * (1 - weich((einU - 0.7) / 0.2)))
		elseif ein.art == "fenster" then
			hoch = max(hoch, 0.85 * (1 - weich((einU - 0.5) / 0.35))) -- hält sich am Rahmen
		end
	end
	-- aus dem Boden steigen: erst die Arme, dann der Rest
	local steigt = 0
	local versatz = hub or Vector3.zero
	local seit = (t - r.steigt) / (AUFSTEHEN * (1 + 0.7 * z.wucht))
	if seit < 1 then
		steigt = 1 - weich((seit - 0.15) / 0.85)
		hoch = max(hoch, steigt * (1 + 0.25 * sin(seit * 18)))
		versatz -= Vector3.new(0, 3.9 * s * steigt, 0)
	end

	-- Zittern (Zünder) und Zucken
	local zit = if z.zittern > 0 then sin(t * 47 + saat) * z.zittern * (1 + nahe * 1.5) else 0
	local ruck = zuckung(t * z.zuck + saat)
	local ruck2 = zuckung(t * z.zuck * 0.63 + saat * 3)

	-- Hüfte: sackt auf dem kaputten Bein durch, pendelt über das Standbein, dreht mit dem vorderen Bein
	local by = -z.tief - 0.06 * lauf - z.sackR * bR - z.sackL * bL + r.stauch * 0.9 - hau * 0.2 * z.hau + hoch * 0.03 + sin(t * 1.5 + saat) * 0.012
	local seitw = z.seit * (bR - bL) + sin(t * 0.8 + saat) * 0.06 * ruhe
	local dreh = cos(ph) * z.dreh * geh
	local kipp = (bL * 0.5 - bR) * z.roll * 0.35
	local becken = neuCF(seitw, by, 0) * winkelCF(0, dreh, kipp)

	-- Rumpf: hängt nach vorn, wirft sich bei jedem Schritt über das kaputte Bein, schlägt mit
	local nick = -z.nick * (0.55 + 0.45 * lauf) - (bR + bL) * z.nicken + sin(t * 1.3 + saat) * 0.03 + r.zuckX + hoch * 0.16 - hau * 0.36 * z.hau - steigt * 0.4 - r.ax * 0.25
	local roll = (bL * z.gerade - bR) * z.roll + sin(t * 0.8 + saat) * 0.05 * (0.4 + 0.6 * ruhe) + r.zuckZ + zit + ruck2 * 0.05
	local gier = -dreh * 1.3 + r.zuckY + (hoch - hau) * 0.22 * r.schlagHand + sin(t * 0.6 + saat * 2) * 0.05
	local rumpf = g.G_Rumpf
	local ort = Vector3.new(seitw * 0.85 + zit * 0.6, by, 0)
	if rumpf then rumpf.Transform = neuCF(ort * s + versatz) * winkelCF(nick, gier, roll) end
	if g.G_Becken then g.G_Becken.Transform = neuCF(becken.Position * s + versatz) * becken.Rotation end

	-- Kopf: hängt schief, schlackert nach, ruckt – und starrt den nächsten Gegner an
	local kopf = g.G_Kopf
	if kopf then
		-- der Hals gleicht aus, damit der sichtbare Kopf in seiner Trefferzone bleibt, auch wenn der Körper kippt und einsackt
		kopf.Transform = neuCF(roll * 0.7 * s, (z.tief * 0.6 + (bR * z.sackR + bL * z.sackL) * 0.4) * s, max(0, -nick) * 0.8 * s) * winkelCF(
			clamp(-nick * 0.72 + z.kopfN * (1 - nahe * 0.7) + r.blickN * 0.6 + sin(t * 0.9 + saat) * 0.05 + cos(ph * 2 - 0.9) * 0.05 * geh + r.zuckX * 0.9 + ruck * 0.12 + hoch * 0.1, -0.5, 0.6),
			clamp(r.blickG - gier * 0.8 + sin(t * 0.5 + saat) * 0.12 * ruhe + ruck2 * 0.3 + r.zuckY * 0.7, -1.1, 1.1),
			clamp(z.kopfR * (1 - 0.35 * nahe) - roll * 0.55 + cos(ph - 1) * z.kopfW * geh + ruck * 0.22 + r.zuckZ * 0.8, -0.65, 0.65))
	end
	local kiefer = g.G_Kiefer
	if kiefer and nah then
		local klappern = if z.klappern > 0 then max(0, sin(t * 27 + saat)) * z.klappern * (0.4 + 0.6 * max(nahe, lauf)) else 0
		kiefer.Transform = winkelCF(-(0.1 + 0.07 * sin(t * 1.7 + saat) + nahe * 0.22 + klappern + max(hoch, hau) * 0.35 + math.abs(ruck) * 0.12 + (bR + bL) * 0.07), 0, z.kieferZ)
	end
	-- Kabel: bleibt senkrecht, wenn der Körper kippt, und schwingt nach (Maul und Kabel sieht man nur aus der Nähe)
	if g.G_Kabel and nah then g.G_Kabel.Transform = winkelCF(-nick * 0.8 - r.ax * 1.7 + sin(t * 3.1 + saat) * 0.08, 0, -roll * 0.8 - r.az * 1.7) end

	-- Arme: hängen, pendeln mit dem anderen Bein, greifen nach dem, der nah ist, und schlagen zu (+ hebt an)
	local greifen = sin(t * 6.5 + saat) * 0.13 * nahe
	for i = 1, 2 do
		local x = if i == 1 then 1 else -1
		local arm = if i == 1 then g.G_ArmR else g.G_ArmL
		local ell = if i == 1 then g.G_EllbogenR else g.G_EllbogenL
		local ruhig, beuge = if i == 1 then z.armR else z.armL, if i == 1 then z.ellR else z.ellL
		local greif = nahe * (if i == 1 then z.greifR else 1)
		-- Hand r.schlagHand schlägt einen Hauch früher als die andere
		local takt = ph + (if i == 1 then PI else 0) - 0.35
		local pendel = cos(takt) * geh
		local w = ruhig + (z.greif - ruhig) * greif + pendel * z.pendel * (1 - 0.6 * greif) + greifen * x + sin(t * 1.2 + saat + i * 2) * 0.05 - nick * 0.55
		w += (z.schlag - w) * min(1, hoch) + (hoch - min(1, hoch)) * 0.8
		w += (-0.45 - nick - w) * hau -- vor dem Körper nach unten, egal wie weit er sich vorbeugt
		local e = beuge + (z.greifEll - beuge) * greif + cos(takt - 0.6) * geh * z.pendelEll * (1 - 0.6 * greif) - greifen * x + ruck * 0.12 * x
		e += (0.45 - e) * min(1, hoch)
		e += (z.hauEll - e) * hau
		if kriecht > 0 then
			-- Ellbogen vor, der Körper zieht nach: abwechselnd, die Arme liegen neben dem Kopf
			local zug = sin(einU * 21 + i * PI)
			w += (2.55 + 0.45 * zug - w) * kriecht
			e += (-0.35 - 0.35 * zug - e) * kriecht
		end
		if arm then arm.Transform = winkelCF(w - r.zuckX * 0.6, x * (0.1 * nahe - 0.05 + 0.35 * hau), x * (z.spreiz * (1 - 0.5 * greif) - z.runter * lauf * (0.55 + 0.45 * sin(takt)) * (1 - 0.7 * greif) * (1 - min(1, hoch)) + 0.25 * min(1, hoch) - 0.12 * hau) + r.zuckZ * 0.5) end
		if ell then ell.Transform = winkelCF(e, x * (0.3 * hau), 0) end
	end

	-- Beine: Die Füße gehen ihren Weg am Boden, das Knie gleicht aus. Das nachgezogene Bein hebt nicht ab, seine Spitze schleift nach vorn.
	local zurueckB = becken:Inverse()
	local boden = -(1.94 + BEIN.huefte)
	local breit = Bau.ZOMBIE_BEIN[r.zart]
	local stil = lauf * z.stil
	for i = 1, 2 do
		local x = if i == 1 then 1 else -1
		local u = if i == 1 then uR else uL
		local anteil = if i == 1 then aR else aL
		local weg, heb, kippF = fussWeg(u, anteil, anteil * lang, stil)
		local schleift = 0
		if u >= anteil then
			heb *= if i == 1 then z.hebR else z.hebL
			if i == 1 and z.schleif > 0 then
				local k = (u - anteil) / (1 - anteil)
				schleift = z.schleif * weich(min(k, 1 - k) * 3.5)
				heb *= 1 - schleift
				kippF += (0.5 - kippF) * schleift
			end
		end
		if i == 1 and kippF < 0 then kippF *= 1 - z.schleif end -- das schleifende Bein setzt flach auf
		weg *= geh
		heb *= geh
		kippF *= geh * (if rz <= 0 then 1 else -0.4)
		local vor, auf = abrollen(kippF, u, anteil, z.ferse, z.spitze, schleift)
		local fx = x * breit + rx * weg
		local fz = rz * weg - vor + (if i == 1 then z.stand else -0.06) * ruhe
		local fy = boden + heb + auf
		if r.luft > 0.01 then
			local faellt = clamp(-ly / 30, 0, 1)
			fy += (-(if i == 1 then 0.62 + 0.4 * faellt else 0.78 + 0.3 * faellt) - fy) * r.luft
			fz += (x * -0.25 - fz) * r.luft
			kippF += (0.5 - 0.4 * faellt - kippF) * r.luft
		end
		if kriecht > 0 then
			fy += 0.5 * max(0, sin(einU * 21 + i * PI)) * kriecht -- zieht abwechselnd ein Knie an
			fz -= 0.25 * kriecht
			kippF += (0.6 - kippF) * kriecht
		end
		local p = zurueckB * Vector3.new(fx, fy, fz)
		bein(g, if i == 1 then "R" else "L", p.X - x * breit, -p.Y, p.Z, kippF, 0)
	end
	if r.einGanz then allesDrehen(g, r.einGanz) end

	-- Zünder: Der Kern pocht, je näher ein Gegner ist, desto schneller und heller
	local glut = r.glut
	if glut and r.zart == 4 then
		r.puls += vergangen * (5 + 26 * nahe * nahe)
		local k = 0.5 + 0.5 * sin(r.puls)
		k = k * k
		glut.Color = Color3.new(1, 0.16 + 0.6 * k, 0.04 + (0.1 + 0.6 * nahe) * k)
	end
end

-- Treffer: Der Körper federt von der Kugel weg (Feder, kein Sprung von einem Bild zum nächsten). Woher sie kam, weiß G.schuss; sonst war es wohl der eigene Schuss.
local function getroffen(r: Rec, cf: CFrame, t: number, anteil: number)
	local von = if t - r.schussSeit < 0.4 then r.schussVon else nil
	if not von then
		local cam = workspace.CurrentCamera
		von = if cam then cam.CFrame.Position else nil
	end
	local weg = if von then cf:VectorToObjectSpace(cf.Position - von) else Vector3.new(0, 0, 1)
	weg = Vector3.new(weg.X, 0, weg.Z)
	weg = if weg.Magnitude > 0.1 then weg.Unit else Vector3.new(0, 0, 1)
	local zombie = r.art == "zombie"
	local weit = (if zombie then 0.3 * GANG[r.zart].leicht else 0.24) * clamp(0.45 + 1.6 * anteil, 0, 1)
	-- wer schon weit ausgelenkt ist (Dauerfeuer), bekommt weniger dazu
	local frei = max(0, 1 - sqrt(r.zuckX * r.zuckX + r.zuckZ * r.zuckZ) / (weit * 1.5 + 0.05))
	local stoss = weit * frei * (if zombie then 23 else 45)
	local quer = (math.random() - 0.5) * 0.7
	r.zuckXV += weg.Z * stoss
	r.zuckZV += (quer - weg.X) * stoss
	r.zuckYV += (if quer < 0 then -1 else 1) * (0.3 + math.random() * 0.5) * stoss
	r.stauchV -= weit * frei * 6
end

-- Schwerer Tritt (Koloss, Boss): Er sackt ein, Staub spritzt weg, in der Nähe wackelt das Bild
local function aufstampfen(r: Rec, cf: CFrame, t: number, weit: number, x: number, spanne: number)
	local z, s = GANG[r.zart], r.s
	r.stauchV -= z.wucht * 2.6
	if weit > 90 or t < r.staub then return end
	r.staub = t + 0.2
	local ort = cf * Vector3.new(x * Bau.ZOMBIE_BEIN[r.zart] * s, -STEHT * s, -spanne * 0.45 * s)
	Effekte.landung(ort, z.wucht * 0.8)
	local nah = max(0, 1 - weit / (25 + 35 * z.wucht))
	Effekte.beben = max(Effekte.beben, min(1, z.wucht * 0.24 * nah))
	if nah > 0 then Waffe.ton("landung", if z.wucht >= 1 then 0.5 else 0.72, 0.5 * z.wucht, ort, 60) end
end

-- Boss springt: Der Server versetzt ihn, wenn der Warnkreis voll ist. Bis dahin fliegt nur das Bild den Bogen dorthin.
local FLUG = 0.55
function G.sprung(pos: Vector3, sek: number)
	for _, r in liste do
		if r.zart == "boss" and not r.wegSeit then
			local nach = pos + Vector3.new(0, STEHT * r.s, 0)
			local weg = nach - r.wurzel.Position
			if Vector3.new(weg.X, 0, weg.Z).Magnitude > 5 then r.sprungNach, r.sprungVon, r.sprungBis, springer = nach, nil, os.clock() + sek, r end
			return
		end
	end
end

-- Ein Fuß des Kampfroboters setzt auf: kurzes Nachfedern, der Schritt klingt, im Sprint stäubt es
local function auftreten(r: Rec, t: number, fern: number, i: number, tempo: number)
	local wucht = weich((tempo - 3) / 14)
	r.wippV -= 1.2 + 2.6 * wucht
	r.axV += 1.6 * wucht
	if fern > Ton.SCHRITT_WEIT then return end
	local f = r.fuesse[i]
	local ort = Vector3.new(f.wx, r.pos.Y - STEHT * r.s, f.wz)
	Ton.fuss(r.figur, tempo, ort)
	if tempo > 14 and t >= r.staub and (fern < 26 or r.figur == Players.LocalPlayer.Character) then
		r.staub = t + 0.1
		Effekte.landung(ort, 0, r.stoff)
	end
end
-- Absprung: Führungsbein wechselt bei jedem Sprung; seitwärts führt das Bein, in dessen Richtung es geht
local function abspringen(r: Rec, cf: CFrame, t: number, fern: number, steigt: number, tempo: number)
	r.fuehrt = if tempo > 5 and math.abs(r.rx) > 0.75 then (if r.rx > 0 then 1 else -1) else -r.fuehrt
	r.stauchV += 1.6
	r.wippV -= 3
	if steigt < 9 then return end -- nur über eine Kante gelaufen
	local eigen = r.figur == Players.LocalPlayer.Character
	if eigen and not Waffe.w then Waffe.ton("sprung", 1, 0.3) end -- im Match klingt er aus Main.client
	if fern < 60 or eigen then Effekte.landung(cf.Position - Vector3.new(0, min(r.boden or STEHT, 6) * r.s, 0), 0.2, r.stoff) end
end
-- Landung: je tiefer der Fall, desto tiefer in die Knie, desto mehr Staub. Wer läuft, läuft weiter: Das Führungsbein setzt zuerst auf.
local function landen(r: Rec, cf: CFrame, t: number, fern: number, tempo: number)
	local stark = clamp((r.fall - 10) / 50, 0.1, 1)
	local rennt = clamp(tempo / 16, 0, 1)
	r.stauchV -= (2.5 + 11.5 * stark) * (1 - 0.25 * rennt)
	r.landW = 11.5 - 5 * stark
	r.landV += stark * (1 - 0.45 * rennt) * r.landW * 2.718
	r.wippV -= 3 + 6 * stark
	r.phase = ZWEIPI + (if r.fuehrt > 0 then 1e-4 else PI + 1e-4)
	local eigen = r.figur == Players.LocalPlayer.Character
	if fern < 70 or eigen then Effekte.landung(cf.Position - Vector3.new(0, STEHT * r.s, 0), stark, r.stoff) end
	if eigen and not Waffe.w then -- Lobby: Dort sieht man sich von außen; im Match machen das Main.client und Haltung.luau
		Waffe.ton("landung", 1.08 - 0.35 * stark, 0.28 + 0.35 * stark)
		Waffe.landeStoss(stark)
	end
end

local function bewegen(r: Rec, dt: number, t: number, nah: boolean, fern: number)
	local s = r.s
	local cf = r.wurzel.CFrame
	local pos = cf.Position
	local blick = cf.LookVector
	local gier = atan2(-blick.X, -blick.Z)
	if r.neu then
		-- frisch im Bild: nichts von früher nachholen
		r.neu = false
		r.schlag = r.figur:GetAttribute("Schlag") -- was außerhalb des Bildes geschah, wird nicht nachgeholt
		r.pos, r.gier, r.v, r.drehTempo = pos, gier, r.wurzel.AssemblyLinearVelocity, 0
		r.vl, r.ax, r.axV, r.az, r.azV = r.v, 0, 0, 0, 0
		r.stauch, r.stauchV, r.kn, r.knV, r.wipp, r.wippV, r.brems, r.bremsV, r.land, r.landV, r.vy, r.wie = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
		r.psiV, r.neigNV, r.neigRV = 0, 0, 0
		r.wA, r.wAV, r.wS, r.wSV = 0, 0, 0, 0
		r.zuckX, r.zuckZ, r.zuckY, r.zuckXV, r.zuckZV, r.zuckYV = 0, 0, 0, 0, 0, 0
	end
	local d = pos - r.pos
	r.pos = pos
	if d.Magnitude > (if r.sprungNach then 3 else 12) then d = Vector3.zero end -- versetzt, nicht gelaufen
	local k = 1 - exp(-dt * 13)
	r.v += (d / dt - r.v) * k
	r.vl += (r.v - r.vl) * (1 - exp(-dt * 5)) -- träge nachlaufend: der Abstand zu r.v ist das Beschleunigen und Bremsen
	local dg = (gier - r.gier + PI) % ZWEIPI - PI
	r.gier = gier
	r.drehTempo += (dg / dt - r.drehTempo) * (1 - exp(-dt * 8))
	local lok = cf:VectorToObjectSpace(r.v) / s
	local lx, ly, lz = lok.X, lok.Y, lok.Z
	local tempo = sqrt(lx * lx + lz * lz)
	if r.inLuft then r.fall = max(r.fall, -d.Y / dt / s) end -- größtes Falltempo des Sprungs (ungeglättet)
	-- Laufrichtung: weich nachgeführt und im Stand gemerkt, sonst springen die Füße beim Anhalten nach vorn
	if tempo > 0.4 then
		local kr = 1 - exp(-dt * 24)
		r.rx += (lx / tempo - r.rx) * kr
		r.rz += (lz / tempo - r.rz) * kr
	end
	local gehSoll = clamp(tempo / 2.2, 0, 1)
	r.geh += (gehSoll - r.geh) * (1 - exp(-dt * (if gehSoll > r.geh then 30 else 13)))
	-- Sprung des Bosses: so weit ist das Bild gerade von der Wurzel weg
	local hub: Vector3? = nil
	local nach = r.sprungNach
	if nach and t > r.sprungBis - FLUG then
		local von = r.sprungVon or pos
		r.sprungVon = von
		local kf = (t - r.sprungBis + FLUG) / FLUG
		if kf >= 1 and ((pos - nach).Magnitude < 2 * s or kf > 2.2) then
			r.sprungNach, r.sprungVon = nil, nil
			r.stauchV -= 7
		else
			kf = min(1, kf)
			ly = (0.5 - kf) * 70
			hub = cf:VectorToObjectSpace(von:Lerp(nach, kf) + Vector3.new(0, 4 * kf * (1 - kf) * min(16, 6 + (nach - von).Magnitude * 0.15), 0) - pos)
		end
	end

	-- Abstand zum Boden (für Ducken, Sprung und Landung) – nur wenige Male je Sekunde getastet
	local robo = r.art ~= "zombie"
	local steigt = d.Y / dt / s
	local b0 = r.boden
	if robo then
		r.vy += (steigt - r.vy) * (1 - exp(-dt * 45))
		local tast = r.bodenAb < math.huge -- in der Siegerehrung und im Menü sagt jemand anderes, wann er in der Luft ist
		if b0 and r.inLuft then
			-- zwischen zwei Tastern mitrechnen: Er landet in dem Bild, in dem die Füße unten sind
			b0 += d.Y / s
			r.boden = b0
			if tast and b0 < STEHT + 0.3 and steigt < 2 then r.bodenAb = 0 end
		elseif tast and (steigt > 9 or nah and math.abs(steigt) > 0.8) then
			r.bodenAb = 0 -- Absprung, Ducken, Stufe: gleich nachsehen, nicht erst nach einer Zehntelsekunde
		end
	end
	if t >= r.bodenAb then
		r.bodenAb = t + (if r.inLuft then 0.04 elseif nah then 0.1 else 0.3)
		local hit = workspace:Raycast(pos, Vector3.new(0, -9 * s, 0), strahl)
		r.boden = if hit then hit.Distance / s else nil
		r.bodenY = if hit then hit.Position.Y else nil -- wo er in der Welt liegt: Die Aura rechnet damit in jedem Bild, auch zwischen zwei Messungen
		local b = r.boden
		if hit then r.stoff = hit.Material end
		-- Spielraum über dem Boden: eng nur beim echten Absprung und wenn er wirklich auf den Boden zufällt. Auf Stufen und Schrägen steht er
		-- leicht höher und steigt oder sinkt dabei auch – das ist weder Sprung noch Landung
		local ab = 0.55
		if robo and b then
			if steigt > 23 then
				ab = 0.15
			elseif not r.inLuft then
				if steigt > -2 then ab = 1.25 end -- die Wurzel ist schon oben, die Mitte noch vor der Stufe
			elseif steigt < -4 and b0 and b < b0 - steigt * dt * 0.5 then
				ab = 0.15
			end
		end
		if math.abs(ly) > 3 then r.ohne = t end
		-- kein Boden gefunden (steht auf etwas anderem oder fliegt hoch): nach dem Tempo; am Scheitel ist es kurz null, das ist noch keine Landung
		local luftJetzt = if b then b > STEHT + ab elseif robo and r.inLuft then t - r.ohne < 0.2 else math.abs(ly) > 3
		if r.inLuft and not luftJetzt then
			-- Landung: einmal kräftig einfedern
			if r.art == "zombie" then r.stauchV -= clamp(r.fall * 0.22, 0.8, 8) else landen(r, cf, t, fern, tempo) end
		elseif luftJetzt and not r.inLuft then
			r.stauchV += 1.2
			r.fall = 4
			if r.art ~= "zombie" then abspringen(r, cf, t, fern, d.Y / dt / s, tempo) end
		end
		r.inLuft = luftJetzt
	end

	r.luft, r.luftV = gleiten(r.luft, r.luftV, if r.inLuft or hub then 1 else 0, 22, dt)
	local b = r.boden
	local tiefSoll = if b and not r.inLuft then clamp(STEHT - b, 0, 0.65) else 0
	if tiefSoll < 0.06 then tiefSoll = 0 end
	r.tief += (tiefSoll - r.tief) * (1 - exp(-dt * (if robo and nah then 60 else 18))) -- nah wird beim Ducken jedes Bild getastet: Die Füße bleiben auf dem Boden
	local rutschSoll = if r.tief > 0.28 and tempo > 19 then 1 else 0
	r.rutsch, r.rutschV = gleiten(r.rutsch, r.rutschV, rutschSoll, 17, dt)

	-- Schrittlänge wächst mit dem Tempo, sonst wirbeln die kurzen Beine
	local zombie = r.art == "zombie"
	local schritt = 0
	local eben = 0 -- so viel schneller (oder langsamer) war er vor einem Augenblick
	if zombie then
		schritt = zombieGang(GANG[r.zart], tempo)
		r.lang = schritt
	else
		eben = sqrt(r.vl.X * r.vl.X + r.vl.Z * r.vl.Z) / s - tempo
		local gleich = tempo + clamp(-eben, 0, 9) * 0.9 -- wer gerade losläuft, macht schon den Schritt für das Tempo, das er gleich hat
		if r.geht then
			if tempo < 1.1 or r.brems > 0.45 and tempo < 6 then r.geht = false end
		elseif tempo > 1.7 and r.brems < 0.4 then
			r.geht = true
			if r.geh < 0.75 then
				-- aus dem Stand: Der hintere Fuß geht zuerst los
				local a, b2 = r.fuesse[1], r.fuesse[2]
				local dran = if (a.x - b2.x) * r.rx + (a.z - b2.z) * r.rz <= 0 then 0 else 0.5
				r.phase = (1 + (gangart(gleich) + 0.03 + dran) % 1) * ZWEIPI
			end
		end
		r.anteil, r.spanne = gangart(gleich, -(r.rx * sin(r.psi) + r.rz * cos(r.psi)))
		schritt = r.spanne / r.anteil
	end
	local davor = r.phase / ZWEIPI
	if zombie then
		-- langsam: kürzere Schritte im gleichen Takt (die Füße machen mit r.geh kleinere Wege)
		schritt *= max(0.3, r.geh)
		r.phase += tempo * dt / schritt * ZWEIPI * (1 - 0.8 * r.luft)
	elseif r.geht and not r.inLuft then
		r.phase += min(sqrt(d.X * d.X + d.Z * d.Z) / s / schritt, 3 * dt) * ZWEIPI -- echter Weg, nicht das geglättete Tempo; schneller trippelt er nie
		local jetzt = r.phase / ZWEIPI
		if math.floor(jetzt) ~= math.floor(davor) then auftreten(r, t, fern, 1, tempo) elseif math.floor(jetzt + 0.5) ~= math.floor(davor + 0.5) then auftreten(r, t, fern, 2, tempo) end
	end
	if zombie and tempo > 1 and r.luft < 0.3 then
		local z = GANG[r.zart]
		if z.wucht > 0 then
			local jetzt = r.phase / ZWEIPI
			local rechts, links = math.floor(jetzt) ~= math.floor(davor), math.floor(jetzt + z.versatz) ~= math.floor(davor + z.versatz)
			if rechts or links then
				local _, aR, aL = zombieGang(z, tempo)
				aufstampfen(r, cf, t, fern, if rechts then 1 else -1, (if rechts then aR else aL) * schritt)
			end
		end
	end
	if r.phase > 1e4 then r.phase %= ZWEIPI end

	-- Feder für Stauchen, Rückstoß und Treffer-Zucken klingen ab
	local n = if dt > 0.035 then 3 else 1
	local h = min(dt, 0.1) / n
	local quer = cf:VectorToObjectSpace(r.v - r.vl) / s
	if zombie then
		for _ = 1, n do
			r.stauchV += (-240 * r.stauch - 19 * r.stauchV) * h
			r.stauch = clamp(r.stauch + r.stauchV * h, -0.3, 0.2)
		end
		-- Treffer-Zucken: beim Kampfroboter straff, beim Zombie schlackert es nach
		r.zuckX, r.zuckXV = feder(r.zuckX, r.zuckXV, 13, 0.46, dt)
		r.zuckZ, r.zuckZV = feder(r.zuckZ, r.zuckZV, 13, 0.46, dt)
		r.zuckY, r.zuckYV = feder(r.zuckY, r.zuckYV, 13, 0.46, dt)
		-- Kabel: Feder, die dem Beschleunigen und jedem Stoß hinterherschwingt
		for _ = 1, n do
			r.axV += (-260 * (r.ax - clamp(quer.Z * 0.05 + r.stauchV * 0.03, -0.5, 0.5)) - 9 * r.axV) * h
			r.ax = clamp(r.ax + r.axV * h, -0.7, 0.7)
			r.azV += (-260 * (r.az - clamp(-quer.X * 0.05 + r.drehTempo * 0.03, -0.5, 0.5)) - 9 * r.azV) * h
			r.az = clamp(r.az + r.azV * h, -0.7, 0.7)
		end
		-- den nächsten Gegner anstarren und nach ihm greifen (nur ein paar Mal je Sekunde gesucht)
		if t >= r.gegnerAb then
			r.gegnerAb = t + 0.25 + math.random() * 0.1
			local best: Rec?, bd = nil, 45
			for _, q in liste do
				if q.art ~= "zombie" and not q.wegSeit then
					local weg = (q.wurzel.Position - pos).Magnitude
					if weg < bd then best, bd = q, weg end
				end
			end
			r.gegner = best
		end
		local naheSoll, gSoll, nSoll = 0, 0, 0
		local q = r.gegner
		if q and not q.wegSeit then
			local rel = cf:PointToObjectSpace(q.wurzel.Position + Vector3.new(0, 1.5 * (q.s - s), 0))
			naheSoll = clamp((15 + 2 * s - rel.Magnitude) / 8, 0, 1)
			gSoll = clamp(atan2(-rel.X, -rel.Z), -0.9, 0.9)
			nSoll = clamp(atan2(rel.Y, sqrt(rel.X * rel.X + rel.Z * rel.Z)), -0.45, 0.45)
		end
		local kn = 1 - exp(-dt * 6)
		r.nahe += (naheSoll - r.nahe) * kn
		r.blickG += (gSoll - r.blickG) * kn
		r.blickN += (nSoll - r.blickN) * kn
		-- steigt gerade aus dem Boden: Erde spritzt weg
		local z = GANG[r.zart]
		if t - r.steigt < AUFSTEHEN * (0.8 + 0.7 * z.wucht) and t >= r.staub then
			r.staub = t + 0.16
			Effekte.landung(pos - Vector3.new(0, STEHT * s, 0), 0.5 + 0.5 * z.wucht)
			if z.wucht >= 1 then Effekte.beben = max(Effekte.beben, 0.3 * max(0, 1 - fern / 70)) end
		end
	else
		-- Hüfte dreht beim Seitwärtslaufen in die Laufrichtung (rückwärts entsprechend andersherum), der Oberkörper zielt weiter nach vorn
		local alpha = if tempo > 0.5 then atan2(-lx, -lz) else 0
		if math.abs(alpha) > 1.95 then r.zurueck = true elseif math.abs(alpha) < 1.35 then r.zurueck = false end
		if r.zurueck and tempo > 0.5 then alpha += if alpha > 0 then -PI else PI end
		-- Dreht er sich gerade schnell um (Kehre), kommt die Hüfte einfach mit
		local dreht = 1 - clamp((math.abs(r.drehTempo) - 3) / 6, 0, 1)
		r.psi, r.psiV = gleiten(r.psi, r.psiV, clamp(alpha, -1.05, 1.05) * 0.8 * clamp(tempo / 4, 0, 1) * dreht, 9.5, dt)
		-- Federn des Kampfroboters: genau gerechnet, bei jeder Bildrate gleich
		for _, f in FEDERN do kern(f, dt) end
		local x, v = r.stauch, r.stauchV
		r.stauch, r.stauchV = clamp(KNIE.a * x + KNIE.b * v, -0.55, 0.14), KNIE.c * x + KNIE.d * v
		x, v = r.zuckX, r.zuckXV
		r.zuckX, r.zuckXV = ZUCK.a * x + ZUCK.b * v, ZUCK.c * x + ZUCK.d * v
		x, v = r.zuckZ, r.zuckZV
		r.zuckZ, r.zuckZV = ZUCK.a * x + ZUCK.b * v, ZUCK.c * x + ZUCK.d * v
		x, v = r.zuckY, r.zuckYV
		r.zuckY, r.zuckYV = ZUCK.a * x + ZUCK.b * v, ZUCK.c * x + ZUCK.d * v
		x, v = r.wipp, r.wippV
		r.wipp, r.wippV = WIPP.a * x + WIPP.b * v, WIPP.c * x + WIPP.d * v
		-- Antenne: schwingt dem Beschleunigen, der Drehung und jedem Stoß hinterher
		local soll = clamp(quer.Z * 0.06 + r.vy * 0.004, -0.5, 0.5)
		x, v = r.ax - soll, r.axV
		r.ax, r.axV = clamp(soll + ANTENNE.a * x + ANTENNE.b * v, -0.8, 0.8), ANTENNE.c * x + ANTENNE.d * v
		soll = clamp(-quer.X * 0.06 + r.drehTempo * 0.03, -0.5, 0.5)
		x, v = r.az - soll, r.azV
		r.az, r.azV = clamp(soll + ANTENNE.a * x + ANTENNE.b * v, -0.8, 0.8), ANTENNE.c * x + ANTENNE.d * v
		-- Bremsen: so viel schneller war er eben noch
		r.brems, r.bremsV = gleiten(r.brems, r.bremsV, if r.inLuft then 0 else weich((eben - 2.5) / 9), 24, dt)
		r.land, r.landV = gleiten(r.land, r.landV, 0, r.landW, dt)
		-- Waffe im Sprint gesenkt; beim Schuss sofort wieder oben
		local tragSoll = if t < r.zielBis or r.stoss > 0.05 then 0 else weich((tempo - 17.5) / 4)
		r.trag += (tragSoll - r.trag) * (1 - exp(-dt * (if tragSoll < r.trag then 40 else 8)))
	end
	r.stoss *= exp(-dt * 12)
	local hum = r.hum
	if hum then
		local hp = hum.Health
		if hp < r.hp - 0.5 then
			getroffen(r, cf, t, (r.hp - hp) / max(1, hum.MaxHealth))
		end
		r.hp = hp
	end
	if t >= r.zielBis then r.ziel = 0 end
	r.nick += (r.ziel - r.nick) * (1 - exp(-dt * 12))

	-- Gesten: nur aus dem Stand, nur nah; Laufen, Zielen oder ein Treffer bricht sie ab
	if not zombie then
		if r.geste and r.geste ~= "jubel" and (tempo > 2 and t - r.gesteSeit > 0.35 or t < r.zielBis or r.inLuft and r.geste ~= "tanz") then
			r.gesteWeg = r.gesteWeg or t -- blendet weich aus (gestikulieren)
		elseif not r.geste and nah and G.standgesten and t >= r.gesteAb then
			if tempo < 0.6 and t >= r.zielBis and not r.inLuft then
				local w = STANDGESTEN[math.random(#STANDGESTEN)]
				if w == "pruefen" and not r.figur:FindFirstChild("Waffe") then w = "strecken" end
				gesteSetzen(r, w, t)
			else
				r.gesteAb = t + 2 + math.random() * 5
			end
		end
	end

	if zombie then zombieStellen(r, t, ly, tempo, hub, nah) else roboterStellen(r, t, dt, lx, ly, lz, tempo, quer) end

	-- Blinzeln: Die Augen gehen kurz aus (bei Zombies flackern sie öfter)
	if (nah or r.blinkt) and t >= r.blinkAb then -- (zu bleiben sie auch in der Ferne nicht)
		r.blinkt = not r.blinkt
		for _, a in r.augen do a.Transparency = if r.blinkt then 1 else 0 end
		r.blinkAb = t + (if r.blinkt then 0.1 elseif math.random() < 0.2 then 0.12 elseif zombie then 1 + math.random() * 3 else 2.2 + math.random() * 4)
	end
end

-- ---------- Roboter in einem Bild ----------
-- Menü und Rangliste: In einem WorldModel rechnet Roblox Gelenke auch in einem ViewportFrame. Der Roboter steht darin, atmet, blinzelt, sieht sich um und macht
-- Gesten – mit derselben Rechnung wie im Spiel. bild(dt) bewegt ihn, geste(name) lässt ihn etwas tun; vonSelbst = im Stand auch einmal ohne Aufforderung winken.
export type Puppe = { bild: (number) -> (), geste: (string) -> (), hoch: (number) -> (), krone: (number) -> CFrame }
-- Wo schwebt die Siegerkrone? Lage im Raum der Wurzel; hoch = ihre Höhe über der Wurzel, wenn er gerade steht. Kleines Wiegen macht sie nicht mit,
-- verbeugt er sich oder schlägt er einen Salto, bleibt sie auf dem Kopf.
function G.krone(r: Rec, hoch: number): CFrame
	local steht = CFrame.new(0, hoch, 0)
	local rumpf, kopf = r.g.G_Rumpf, r.g.G_Kopf
	if not rumpf or not kopf then return steht end
	local still = CFrame.new()
	local ruhe = rumpf.C0 * rumpf.C1:Inverse() * kopf.C0 * kopf.C1:Inverse()
	local jetzt = rumpf.C0 * (rumpf.Transform or still) * rumpf.C1:Inverse() * kopf.C0 * (kopf.Transform or still) * kopf.C1:Inverse()
	local sitzt = jetzt * ruhe:Inverse() * steht
	return steht:Lerp(sitzt, weich(((sitzt.Position - steht.Position).Magnitude - 0.5) / 0.7))
end
function G.puppe(figur: Model, vonSelbst: boolean?): Puppe?
	if not anmelden(figur, false) then return nil end
	local r = table.remove(liste) :: Rec -- in der Liste der Mitspieler hat er nichts zu suchen
	r.bodenAb = math.huge -- unter ihm ist kein Boden, den man suchen könnte
	if not vonSelbst then r.gesteAb = math.huge end
	return {
		bild = function(dt: number) bewegen(r, clamp(dt, 1 / 240, 0.1), os.clock(), true, 0) end,
		geste = function(name: string)
			if GESTEN[name] then gesteSetzen(r, name, os.clock()) end
		end,
		hoch = function(stoss: number) r.stauchV += stoss end, -- federt in den Knien (−) oder reckt sich (+)
		krone = function(hoch: number): CFrame return G.krone(r, hoch) end,
	}
end

-- Jemand hat eine Granate geworfen: Der Arm schnellt nach vorn. Kam das Ausholen bei uns nicht mehr an, hebt er sich dabei kurz mit
function G.wurf(figur: Model)
	local r = G.von(figur)
	if not r then return end
	if r.wA < 0.4 then r.wAV = max(r.wAV, 14) end
	r.wurfBis = os.clock() + 0.16
end

-- ---------- Schüsse der anderen ----------
-- Der Server meldet jeden Schuss mit Start und Enden: Der Roboter dort ruckt zurück und schaut kurz in die Schussrichtung.
function G.schuss(von: any, nach: any)
	if typeof(von) ~= "Vector3" or type(nach) ~= "table" then return end
	-- wer nah am Ende der Kugel steht, merkt sich, woher sie kam: Dorthin zuckt und zerfällt er weg
	local treffer = nach[1]
	if typeof(treffer) == "Vector3" then
		local jetzt = os.clock()
		for _, r in liste do
			local d = r.pos - treffer
			if math.abs(d.X) < 2.4 * r.s and math.abs(d.Z) < 2.4 * r.s and math.abs(d.Y) < 3 * r.s and (r.pos - von).Magnitude > 3 then r.schussVon, r.schussSeit = von, jetzt end
		end
	end
	local best: Rec?, bd = nil, 3.2
	for _, r in liste do
		if r.art ~= "zombie" and not r.wegSeit then
			local d = (r.pos - von).Magnitude / max(1, r.s)
			if d < bd then best, bd = r, d end
		end
	end
	if not best then return end
	best.stoss = min(1, best.stoss + 0.75)
	local ende = nach[1]
	if typeof(ende) == "Vector3" then
		local weg = ende - von
		if weg.Magnitude > 2 then
			best.ziel = clamp(math.asin(clamp(weg.Y / weg.Magnitude, -1, 1)), -0.7, 0.7)
			best.zielBis = os.clock() + 1.2
		end
	end
end

-- ---------- Zerfallen beim Abschuss ----------
-- Blechteile kommen aus einem festen Vorrat: Form, Größe und Farbe vom echten Roboter. Sie kippen in Schussrichtung weg (oben mehr als unten), überschlagen sich,
-- schlagen beim ersten Aufprall Funken, rollen aus und verblassen.
type Wrack = { teil: Part, start: number, bis: number, frei: boolean, fest: boolean, fiel: number, funkte: boolean } -- fiel: Falltempo im letzten Bild
local vorrat: { Wrack } = {}
local LAGER = CFrame.new(0, 20000, 60)
local DAUER = 2.6
G.vorrat = vorrat

local function wrackTeil(t: number): Wrack?
	local grenze = if Leistung.stufe >= 3 then 36 elseif Leistung.stufe == 2 then 21 else 12
	local alt: Wrack? = nil
	for _, w in vorrat do
		if w.frei and w.teil.Parent then return w end
		if not alt or w.start < alt.start then alt = w end
	end
	if #vorrat >= grenze then return if alt and t - alt.start > 0.5 then alt else nil end
	local p = Instance.new("Part")
	p.Name = "Wrackteil"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CustomPhysicalProperties = PhysicalProperties.new(0.01, 0.4, 0.35, 1, 1) -- fast ohne Gewicht: schiebt niemanden
	p.CFrame = LAGER
	p.Parent = workspace:FindFirstChild("Effekte") or workspace
	local w: Wrack = { teil = p, start = 0, bis = 0, frei = true, fest = false, fiel = 0, funkte = false }
	table.insert(vorrat, w)
	return w
end

-- e = Meldung „kill“ vom Server. Gibt true zurück, wenn der Roboter in seine eigenen Teile zerfallen ist (sonst nimmt Waffe.luau einfache Brocken).
-- faerben (Abgang.luau): bekommt jedes Wrackteil, sobald es fliegt, und darf Farbe, Material und Ende („bis“, nur früher) ändern.
function G.zerfall(e: any, faerben: ((any) -> ())?): boolean
	if type(e) ~= "table" or typeof(e.pos) ~= "Vector3" then return false end
	local cam = workspace.CurrentCamera
	if not cam then return false end
	-- Wer den Abschuss gemacht hat, reißt die Faust hoch – und von ihm weg fliegen die Teile
	local von: Vector3? = nil
	if type(e.taeter) == "string" and e.taeter ~= e.opfer then
		for _, r in liste do
			if r.name == e.taeter and not r.wegSeit then
				von = r.wurzel.Position
				if r.art ~= "zombie" then gesteSetzen(r, "jubel", os.clock()) end
				break
			end
		end
	end
	if (cam.CFrame.Position - e.pos).Magnitude > G.FERN then return false end
	local best: Rec?, bd = nil, 7
	for _, r in liste do
		if not r.zerfallen then
			local d = (r.wurzel.Position - e.pos).Magnitude / max(1, r.s) + (if r.name == e.opfer then 0 else 3)
			if d < bd then best, bd = r, d end
		end
	end
	if not best then return false end
	best.zerfallen = true
	local t = os.clock()
	local hoechstens = if Leistung.stufe >= 3 then 12 elseif Leistung.stufe == 2 then 7 else 4
	if best.art == "zombie" and best.zart ~= "boss" then hoechstens = math.ceil(hoechstens * 0.6) end
	local mitte = best.wurzel.Position
	if not von and t - best.schussSeit < 0.6 then von = best.schussVon end
	local richtung: Vector3? = nil -- waagerecht vom Schützen weg; ohne Schützen (Gift, Sturz) fliegt alles rundum auseinander
	if von then
		local weg = Vector3.new(mitte.X - von.X, 0, mitte.Z - von.Z)
		if weg.Magnitude > 0.5 then richtung = weg.Unit end
	end
	local anzahl = 0
	-- Der Hut fliegt als Ganzes davon
	local hutNr, kopfTeil, auge = best.figur:GetAttribute("HutNr"), best.brocken[1], best.augen[1]
	if type(hutNr) == "number" and kopfTeil and auge then
		SkinLeben.hutFliegt(hutNr, kopfTeil.CFrame, auge.Color, best.s, best.v * 0.35 + Vector3.new((math.random() - 0.5) * 12, if e.kopf then 44 else 32, (math.random() - 0.5) * 12))
	end
	for i, q in best.brocken do
		if anzahl >= hoechstens then break end
		if q.Transparency >= 1 then continue end -- hat der Skin ausgeblendet
		local w = wrackTeil(t)
		if not w then break end
		anzahl += 1
		local p = w.teil
		w.start, w.bis, w.frei, w.fest = t, t + DAUER + math.random() * 0.5, false, false
		p.Shape = if q:FindFirstChildOfClass("SpecialMesh") then Enum.PartType.Ball elseif q:IsA("Part") then q.Shape else Enum.PartType.Block
		p.Size = q.Size * 0.92
		p.Color = q.Color
		p.Material = q.Material
		p.Transparency = 0
		p.CanCollide = false
		p.CFrame = q.CFrame
		p.Anchored = false
		w.fiel, w.funkte = 0, false
		local weg = q.Position - mitte
		local hoch = clamp(weg.Y / (STEHT * best.s), -1, 1) -- −1: Füße, 0: Bauch, 0,7: Kopf
		weg = Vector3.new(weg.X + (math.random() - 0.5) * 1.2, 0, weg.Z + (math.random() - 0.5) * 1.2)
		if weg.Magnitude < 0.1 then weg = Vector3.new(0.5, 0, 0) end
		local kopf = i == 1
		local auf = (if kopf then (if e.kopf then 34 else 20) else 5 + 7 * max(0, hoch)) + math.random() * 9
		if richtung then
			-- der Schuss reißt den Oberkörper mit, die Beine kippen fast auf der Stelle um; alles überschlägt sich nach vorn
			local schub = 3 + 11 * max(0, 0.45 + 0.55 * hoch) + math.random() * 5
			if kopf and e.kopf then schub += 8 end
			p.AssemblyLinearVelocity = best.v * 0.5 + weg.Unit * (2 + math.random() * 5) + richtung * schub + Vector3.new(0, auf, 0)
			p.AssemblyAngularVelocity = Vector3.yAxis:Cross(richtung) * (5 + schub * 0.9) + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 12
		else
			p.AssemblyLinearVelocity = best.v * 0.35 + weg.Unit * (5 + math.random() * 11) + Vector3.new(0, auf + 5, 0)
			p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 26
		end
		if faerben then faerben(w) end
	end
	return anzahl > 0
end

local funkenAb = 0
local function wrackBild(t: number)
	for i = #vorrat, 1, -1 do
		local w = vorrat[i]
		if not w.frei then
			local p = w.teil
			if not p.Parent then
				-- unter die Welt gefallen oder mit dem Ordner gelöscht
				table.remove(vorrat, i)
			elseif t >= w.bis then
				w.frei = true
				p.Anchored = true
				p.CanCollide = false
				p.CFrame = LAGER
			else
				-- erst auseinanderfliegen, dann gegen Boden und Wände stoßen (sonst drücken sich ineinander steckende Teile weg)
				if not w.fest and t - w.start > 0.12 then
					w.fest = true
					p.CanCollide = true
				end
				-- erster harter Aufprall: Funken und ein Klacken (höchstens alle 0,07 s eines, egal wie viele Teile fallen)
				local fall = p.AssemblyLinearVelocity.Y
				if w.fest and not w.funkte and w.fiel < -8 and fall > w.fiel + 7 then
					w.funkte = true
					if t >= funkenAb and Leistung.stufe >= 2 then
						funkenAb = t + 0.07
						local unten = p.Position - Vector3.new(0, min(p.Size.X, p.Size.Y, p.Size.Z) / 2, 0)
						Effekte.treffer(unten, Vector3.yAxis, false)
						Waffe.ton("einschlag", 0.55 + math.random() * 0.3, 0.3, unten, 45)
					end
				end
				w.fiel = fall
				local rest = w.bis - t
				if rest < 0.5 then p.Transparency = 1 - rest * 2 end
			end
		end
	end
end

-- ---------- Jedes Bild ----------
local nr = 0
local offenAb = 0
function G.bild(dt: number)
	if dt <= 0 then return end
	local t = os.clock()
	nr += 1
	G.gerechnet = 0
	wrackBild(t)
	if t >= offenAb then
		offenAb = t + 0.05
		for i = #offen, 1, -1 do
			local o = offen[i]
			if t > o.bis or not o.figur.Parent or (o.figur:GetAttribute("Bauart") ~= nil and anmelden(o.figur, o.frisch and o.bis - t > 7.8)) then table.remove(offen, i) end
		end
	end
	if t >= strahlAb then
		strahlAb = t + 1
		local l: { Instance } = {}
		for _, n in { "Karte", "Lobby" } do
			local o = workspace:FindFirstChild(n)
			if o then table.insert(l, o) end
		end
		strahl.FilterDescendantsInstances = l
	end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local ccf = cam.CFrame
	local cpos = ccf.Position
	local vs: Vector2? = cam.ViewportSize
	local seitV = if vs and vs.Y > 1 then vs.X / vs.Y else 1.8
	local hochT = math.tan(math.rad(cam.FieldOfView) / 2)
	local breitT = hochT * seitV
	local ich = Players.LocalPlayer.Character
	local nahWeite = if Leistung.stufe >= 3 then 75 elseif Leistung.stufe == 2 then 48 else 30
	for i = #liste, 1, -1 do
		local r = liste[i]
		if not r.figur.Parent then
			-- noch kurz merken: Die Meldung „kill“ kann nach dem Verschwinden der Figur ankommen
			local seit = r.wegSeit
			if not seit then
				r.wegSeit = t
			elseif t - seit > 1 then
				table.remove(liste, i)
			end
			continue
		end
		r.rest += dt
		if r.art == "zombie" then
			-- auch wer gerade nicht im Bild ist: Seine Trefferzonen klettern mit
			if r.figur:GetAttribute("EinZahl") ~= r.einZahl then ZmEinbruch.pruefen(r, t, r.neuDa) end
			r.neuDa = false
			if r.ein then ZmEinbruch.figur(r, t) end
		end
		local pos = r.wurzel.Position
		local rel = ccf:PointToObjectSpace(pos)
		local weit = (pos - cpos).Magnitude
		local rand = 3.5 * r.s
		local vorn = -rel.Z
		local sichtbar = weit < G.FERN and vorn > -rand and math.abs(rel.X) < max(0, vorn) * breitT + rand and math.abs(rel.Y) < max(0, vorn) * hochT + rand
		if sichtbar and r.figur == ich and weit < 2.6 * r.s then sichtbar = false end -- Ich-Sicht: Man sieht sich selbst nicht
		if not sichtbar then
			r.neu = true
			r.rest = 0
			continue
		end
		local nah = weit < nahWeite
		if nah or r.ein or (nr + i) % (if weit < 95 then 2 else 3) == 0 then
			-- Teile können nachgeladen werden: Gelenke dann neu einsammeln
			if t >= r.pruefAb then
				r.pruefAb = t + 2
				r.waffe = r.figur:FindFirstChild("Waffe") ~= nil
				local g = r.g.G_Rumpf
				if g and not g.Parent then
					table.remove(liste, i)
					gekommen(r.figur, true)
					continue
				end
			end
			if r.figur == ich then r.stoss = max(r.stoss, Waffe.rueckstoss) end
			local d = min(r.rest, 0.2)
			r.rest = 0
			G.gerechnet += 1
			bewegen(r, d, t, nah, weit)
		end
	end
end

-- Kurz vor dem Zeichnen: Hat der Server den springenden Boss gerade versetzt, muss das Bild sofort mit – sonst blitzt er ein Bild lang doppelt so weit weg auf.
function G.vorBild()
	local r = springer
	if not r then return end
	if r.wegSeit or not r.sprungNach then
		springer = nil
	elseif r.sprungVon and (r.wurzel.Position - r.pos).Magnitude > 3 then
		bewegen(r, 1 / 240, os.clock(), true, 0)
	end
end

function G.start()
	for _, kind in workspace:GetChildren() do gekommen(kind, true) end
	workspace.ChildAdded:Connect(function(kind)
		gekommen(kind)
		-- gleich unter die Erde damit, sonst steht der neue Zombie ein Bild lang da und verschwindet dann
		local r = liste[#liste]
		local cam = workspace.CurrentCamera
		if r and r.figur == kind and r.art == "zombie" then
			ZmEinbruch.pruefen(r, os.clock(), true)
			ZmEinbruch.figur(r, os.clock())
		end
		if r and cam and r.figur == kind and r.art == "zombie" and G.aufstehen then bewegen(r, 1 / 60, os.clock(), true, (r.wurzel.Position - cam.CFrame.Position).Magnitude) end
	end)
	RunService:BindToRenderStep("BlechduellRegung", Enum.RenderPriority.Character.Value, G.vorBild)
	RunService.PreSimulation:Connect(G.bild)
end

return G
