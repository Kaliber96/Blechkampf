--!strict
-- Bewegung der Roboter: gehen, ducken, rutschen, springen, atmen, zielen, Rückstoß, Treffer-Zucken, Blinzeln und das Zerfallen beim Abschuss.
-- Alles hier ist nur Bild auf dem eigenen Rechner. Verstellt wird allein Motor6D.Transform der Gelenke aus Bau.luau (das überträgt Roblox nicht);
-- die Trefferzonen „Head“, „Rumpf“, „Visier“, „Sockel“ und „Schweber“ hängen fest an der Wurzel und bewegen sich nie mit.
-- Rechenzeit: nah jedes Bild, mittel jedes 3. Bild, ab 150 Studs, hinter der Kamera oder in der eigenen Ich-Sicht gar nicht.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local Leistung = require(script.Parent.Leistung)
local Waffe = require(script.Parent.Waffe)

local G = {}
G.FERN = 150 -- ab hier bewegt sich nichts mehr (Studs)
G.gerechnet = 0 -- so viele Figuren wurden im letzten Bild bewegt (für die Prüfung)

local PI, ZWEIPI = math.pi, math.pi * 2
local sin, cos, atan2, sqrt, exp, clamp, max, min = math.sin, math.cos, math.atan2, math.sqrt, math.exp, math.clamp, math.max, math.min
local neuCF, winkelCF = CFrame.new, CFrame.Angles

local BEIN = Bau.BEIN
local STEHT = 2.3 -- Abstand Wurzel–Boden im Stand (Studs bei Größe 1)
local GESTRECKT = 2 * BEIN.l

type Rec = {
	figur: Model, wurzel: BasePart, hum: Humanoid?, s: number, art: string, zart: number | string, name: string,
	g: { [string]: Motor6D }, augen: { BasePart }, brocken: { BasePart },
	pos: Vector3, v: Vector3, phase: number, saat: number, gier: number, drehTempo: number,
	boden: number?, bodenAb: number, luft: number, inLuft: boolean, fall: number, tief: number, rutsch: number,
	stauch: number, stauchV: number, stoss: number, zuckX: number, zuckZ: number, hp: number,
	ziel: number, nick: number, zielBis: number, blinkAb: number, blinkt: boolean,
	rest: number, neu: boolean, wegSeit: number?, zerfallen: boolean, pruefAb: number,
	schlag: any, schlagSeit: number, hebt: number, bildAb: number, geste: string?, gesteSeit: number, gesteAb: number,
}
local liste: { Rec } = {}
local offen: { { figur: Model, bis: number } } = {}

-- Humpeln, Haltung und Eigenarten je Zombie-Art
type Gang = { roll: number, nick: number, humpel: number, arm: number, kopf: number, schritt: number, zittern: number }
local GANG: { [number | string]: Gang } = {
	{ roll = 0.17, nick = -0.12, humpel = 0.45, arm = 0.28, kopf = 0.2, schritt = 1, zittern = 0 },
	{ roll = 0.09, nick = -0.14, humpel = 0.9, arm = -0.3, kopf = 0.12, schritt = 0.75, zittern = 0 },
	{ roll = 0.13, nick = -0.07, humpel = 0.8, arm = 0.12, kopf = 0.06, schritt = 1.2, zittern = 0 },
	{ roll = 0.12, nick = -0.08, humpel = 0.6, arm = 0.3, kopf = 0.14, schritt = 0.9, zittern = 0.025 },
	boss = { roll = 0.11, nick = -0.1, humpel = 0.85, arm = 0.18, kopf = 0.05, schritt = 1.25, zittern = 0 },
}

-- Was beim Abschuss als Blechteil davonfliegt, das Wichtigste zuerst (auf schwächeren Geräten nur der Anfang der Liste)
local BROCKEN = { "Kuppel", "Schaedel", "Bauch", "PanzerL", "PanzerR", "StiefelL", "StiefelR", "Tornister", "SchulterL", "SchulterR", "HandL", "HandR", "BrustL", "BrustR", "SchieneL", "SchieneR", "ArmL", "ArmR", "BeinL", "BeinR", "Brustplatte", "Brustpanzer", "SchienbeinL", "SchienbeinR", "Sockel" }

-- ---------- Figuren anmelden ----------
local function anmelden(figur: Model): boolean
	local a = figur:GetAttribute("Bauart")
	local wurzel = figur.PrimaryPart or figur:FindFirstChild("HumanoidRootPart") :: BasePart?
	local soll = figur:GetAttribute("Gelenke")
	if type(a) ~= "string" or not wurzel or type(soll) ~= "number" then return false end
	local g: { [string]: Motor6D } = {}
	local n = 0
	for _, t in figur:GetDescendants() do
		if t:IsA("Motor6D") and t.Name ~= "SkinZug" and t.Part0 and t.Part1 then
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
	for _, name in BROCKEN do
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
		boden = nil, bodenAb = 0, luft = 0, inLuft = false, fall = 0, tief = 0, rutsch = 0,
		stauch = 0, stauchV = 0, stoss = 0, zuckX = 0, zuckZ = 0, hp = if hum then hum.Health else 0,
		ziel = 0, nick = 0, zielBis = 0, blinkAb = os.clock() + 1 + math.random() * 4, blinkt = false,
		rest = 0, neu = true, wegSeit = nil, zerfallen = false, pruefAb = 0,
		schlag = figur:GetAttribute("Schlag"), schlagSeit = -9, hebt = 0, bildAb = 0, geste = nil, gesteSeit = 0, gesteAb = os.clock() + 2 + math.random() * 7,
	})
	return true
end

local function gekommen(kind: Instance)
	if not kind:IsA("Model") then return end
	if kind:GetAttribute("Bauart") ~= nil and anmelden(kind) then return end
	-- Roblox liefert eine Figur manchmal stückweise: ein paar Sekunden lang wieder nachsehen
	table.insert(offen, { figur = kind, bis = os.clock() + 8 })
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

-- Bein der Kampfroboter: Fuß an die Stelle (fx seitlich, tief unter der Hüfte, fz nach hinten) setzen, das Knie zeigt nach vorn
local function bein(g: { [string]: Motor6D }, seite: string, fx: number, tief: number, fz: number, zehen: number)
	local huefte, knie, fuss = g["G_Bein" .. seite], g["G_Knie" .. seite], g["G_Fuss" .. seite]
	if not huefte or not knie or not fuss then return end
	local weit = clamp(sqrt(tief * tief + fz * fz), 0.28, GESTRECKT - 0.001)
	local beuge = math.acos(weit / GESTRECKT)
	local zu = atan2(fz, tief)
	huefte.Transform = winkelCF(0, 0, atan2(fx, tief)) * winkelCF(beuge - zu, 0, 0)
	knie.Transform = winkelCF(-2 * beuge, 0, 0)
	fuss.Transform = winkelCF(zu + beuge - zehen, 0, 0)
end

-- ---------- Gesten ----------
-- Im Stand kratzt sich ein Roboter am Kopf, streckt sich, prüft seine Waffe oder winkt; nach einem Abschuss reißt er die Faust hoch; in der Lobby wird getanzt.
-- Eine Geste legt sich über die Grundhaltung und blendet weich ein und aus. Wer losläuft oder zielt, bricht sie ab (der Jubel läuft weiter).
local GESTEN: { [string]: number } = { winken = 2.2, kratzen = 1.8, strecken = 2.0, pruefen = 2.4, jubel = 1.2, tanz = 3.0 }
local STANDGESTEN = { "winken", "kratzen", "strecken", "pruefen" }
G.GESTEN = GESTEN
G.standgesten = true -- aus für Prüfungen, die eine ruhige Figur brauchen
local function gesteSetzen(r: Rec, name: string, t: number)
	r.geste, r.gesteSeit = name, t
	r.gesteAb = t + GESTEN[name] + 4 + math.random() * 9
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
	if k >= 1 or k < 0 then
		r.geste = nil
		return
	end
	local g, s = r.g, r.s
	local a = min(1, min(k, 1 - k) * 5) -- weich ein und aus
	a = a * a * (3 - 2 * a)
	local rumpf, kopf, re, li = g.G_Rumpf, g.G_Kopf, g.G_ArmR, g.G_ArmL
	if not rumpf or not kopf or not re or not li then return end
	if name == "winken" then
		li.Transform = li.Transform:Lerp(winkelCF(1.7, 0, -0.75 + sin(t * 11) * 0.38), a)
		kopf.Transform *= winkelCF(0, 0, 0.14 * a)
		rumpf.Transform *= winkelCF(0, 0, -0.06 * a)
	elseif name == "kratzen" then
		li.Transform = li.Transform:Lerp(winkelCF(1.55 + sin(t * 20) * 0.08, -0.75, 0.1), a)
		kopf.Transform *= winkelCF(-0.12 * a, 0.2 * a, 0.2 * a)
	elseif name == "strecken" then
		li.Transform = li.Transform:Lerp(winkelCF(0.9, 0, -1.25 + sin(t * 8) * 0.05), a)
		re.Transform *= winkelCF(-0.35 * a, 0, 0.3 * a)
		rumpf.Transform *= winkelCF(0.16 * a, 0.12 * a, 0)
		kopf.Transform *= winkelCF(0.25 * a, 0, 0)
	elseif name == "pruefen" then
		-- Waffe quer vor den Körper heben, drehen und daran entlangschauen
		re.Transform = re.Transform:Lerp(winkelCF(0.35, 0.7, 0) * winkelCF(0, 0, sin(k * PI * 2) * 0.55), a)
		li.Transform = li.Transform:Lerp(winkelCF(0.25, -0.5, 0), a)
		kopf.Transform *= winkelCF(-0.25 * a, -0.3 * a, 0)
	elseif name == "jubel" then
		local stoss = math.abs(sin(k * PI * 3))
		li.Transform = li.Transform:Lerp(winkelCF(1.9 + stoss * 0.5, 0, -0.25), a)
		rumpf.Transform *= neuCF(0, stoss * 0.12 * a * s, 0) * winkelCF(0.08 * a, 0, 0.05 * a)
		kopf.Transform *= winkelCF(0.14 * a, 0, 0)
	elseif name == "tanz" then
		-- im Takt wippen, Hüfte und Schultern gegeneinander, Arme abwechselnd hoch
		local takt = t * 8.4
		rumpf.Transform = neuCF(sin(takt * 0.5) * 0.12 * a * s, (hoch - math.abs(sin(takt * 0.5)) * 0.12 * a) * s, 0) * winkelCF(nick, sin(takt * 0.5) * 0.42 * a, roll + sin(takt * 0.5) * 0.16 * a)
		li.Transform = li.Transform:Lerp(winkelCF(1.3 + sin(takt * 0.5) * 0.9, 0, -0.5), a)
		re.Transform = re.Transform:Lerp(winkelCF(1.3 - sin(takt * 0.5) * 0.9, 0, 0.5), a)
		kopf.Transform *= winkelCF(sin(takt) * 0.12 * a, -sin(takt * 0.5) * 0.3 * a, 0)
	end
end

local function roboterStellen(r: Rec, t: number, lx: number, lz: number, tempo: number)
	local g, s = r.g, r.s
	local geh = clamp(tempo / 14, 0, 1) * (1 - r.luft)
	local rx, rz = 0, -1
	if tempo > 0.5 then rx, rz = lx / tempo, lz / tempo end
	local ph = r.phase
	local sph = sin(ph)
	local ruhe = 1 - geh
	local atem = sin(t * 1.9 + r.saat) * ruhe
	local rutsch = r.rutsch
	-- Nur so weit neigen, dass der sichtbare Kopf in seiner Trefferzone bleibt.
	-- Rumpf: neigt sich in die Laufrichtung, wippt zweimal je Doppelschritt, dreht gegen die Beine
	local nick = clamp(lz * 0.007, -0.14, 0.12) * (1 - rutsch) + rutsch * 0.16 - r.tief * 0.22 * (1 - rutsch) + r.zuckX
	local roll = clamp(-lx * 0.007, -0.13, 0.13) + r.zuckZ + clamp(r.drehTempo * 0.012, -0.08, 0.08)
	local hoch = cos(ph * 2) * 0.055 * geh + atem * 0.035 + r.stauch - r.tief * 0.12
	if r.art == "schweber" then hoch += sin(t * 2.3 + r.saat) * 0.05 end
	local rumpf = g.G_Rumpf
	if rumpf then rumpf.Transform = neuCF(0, hoch * s, 0) * winkelCF(nick, sph * 0.1 * geh, roll) end
	-- Kopf: schaut dorthin, wohin er zielt; im Stand sieht er sich um; der Rumpf-Neigung wirkt er entgegen
	local kopf = g.G_Kopf
	if kopf then
		local um = sin(t * 0.55 + r.saat) * sin(t * 0.23 + r.saat * 2) * 0.35 * ruhe * (if t < r.zielBis then 0 else 1)
		kopf.Transform = neuCF(0, r.stauch * 0.35 * s, 0) * winkelCF(clamp(r.nick * 0.7 - nick * 0.75, -0.4, 0.4), um + clamp(r.drehTempo * 0.05, -0.35, 0.35), -roll * 0.6)
	end
	-- Rechter Arm trägt die Waffe: bleibt waagerecht, folgt dem Ziel, ruckt beim Schuss hoch und zurück
	local re, li = g.G_ArmR, g.G_ArmL
	if re then re.Transform = neuCF(0, 0, r.stoss * 0.2 * s) * winkelCF(r.nick - nick + r.stoss * 0.3 + sph * 0.07 * geh + atem * 0.03, 0, 0) end
	-- Linker Arm schwingt gegen das linke Bein; in der Luft geht er zur Seite hoch
	if li then li.Transform = winkelCF(-nick - sph * rz * 0.6 * geh + atem * 0.06 + r.luft * 0.35 + rutsch * 0.5, 0, -(r.luft * 0.55 + geh * 0.08 + rutsch * 0.4)) end
	if r.geste then gestikulieren(r, t, nick, roll, hoch) end
	if r.art ~= "beine" then return end
	-- Beine: Der Fuß läuft in Laufrichtung vor (angehoben) und am Boden zurück
	local stand = -BEIN.huefte -- nur zur Lesbarkeit: Hüfte liegt so tief unter der Wurzel
	local bodenT = clamp(1.94 - stand - r.tief, 0.3, GESTRECKT)
	for i = 1, 2 do
		local p = if i == 1 then ph else ph + PI
		local weg = sin(p) * 0.58 * geh -- die langen Beine (R-1.7) greifen weiter aus
		local heb = max(0, cos(p)) * 0.38 * geh
		local vor = if i == 1 then 1 else -1
		local tief = bodenT - heb
		local fz = weg * rz + vor * 0.05 * ruhe
		local fx = weg * rx * 0.7
		if r.luft > 0.01 then
			-- Sprung: Beine anziehen, eins vorn, eins hinten
			tief += ((if i == 1 then 0.6 else 0.74) - tief) * r.luft
			fz += (vor * -0.26 - fz) * r.luft
			fx *= 1 - r.luft
		end
		if rutsch > 0.01 then
			-- Rutschen: ein Bein weit nach vorn gestreckt, das andere angewinkelt
			tief += (0.36 - tief) * rutsch
			fz += ((if i == 1 then -0.8 else -0.25) - fz) * rutsch
		end
		bein(g, if i == 1 then "R" else "L", fx, tief, fz, heb * 1.3 + r.luft * 0.4 - rutsch * 0.5)
	end
end

local function zombieStellen(r: Rec, t: number, lx: number, lz: number, tempo: number)
	local g, s = r.g, r.s
	local z = GANG[r.zart]
	local geh = clamp(tempo / 7, 0, 1)
	local rx, rz = 0, -1
	if tempo > 0.4 then rx, rz = lx / tempo, lz / tempo end
	local ph = r.phase
	local sph = sin(ph)
	-- Zittern (Zünder): schnell und klein
	local zit = if z.zittern > 0 then sin(t * 47 + r.saat) * z.zittern else 0
	-- Auf dem kaputten (rechten) Bein sackt der Körper ein und kippt zur Seite
	local sack = max(0, sph) * (1 - z.humpel) * 0.22 * geh
	local rumpf = g.G_Rumpf
	-- Schlag: Der Server zählt „Schlag“ hoch, wenn er trifft. Die Arme fliegen kurz hoch und hauen herunter, der Körper geht mit.
	local nr = r.figur:GetAttribute("Schlag")
	if nr ~= r.schlag then r.schlag, r.schlagSeit = nr, t end
	local her = t - r.schlagSeit
	local hieb = 0
	if her < 0.6 then
		hieb = if her < 0.08 then her / 0.08 * 1.1 elseif her < 0.2 then 1.1 - (her - 0.08) / 0.12 * 1.9 else -0.8 * (1 - (her - 0.2) / 0.4)
	end
	-- Boss: hebt die Arme, solange der Warnkreis läuft
	local vergangen = clamp(t - r.bildAb, 0, 0.2)
	r.bildAb = t
	r.hebt += ((if r.figur:GetAttribute("Holt") == true then 1 else 0) - r.hebt) * (1 - exp(-vergangen * 7))
	if r.hebt > 0.01 then hieb = max(hieb, r.hebt * 1.5) end
	local nick = z.nick * (0.4 + 0.6 * geh) + sin(t * 1.3 + r.saat) * 0.03 + r.zuckX + hieb * 0.22
	local roll = -sph * z.roll * geh + sin(t * 0.8 + r.saat) * 0.035 + r.zuckZ + zit
	if rumpf then rumpf.Transform = neuCF(zit * s, (cos(ph * 2) * 0.05 * geh - sack + r.stauch) * s, 0) * winkelCF(nick, sph * 0.12 * geh, roll) end
	local kopf = g.G_Kopf
	if kopf then kopf.Transform = winkelCF(-nick * 0.7 + sin(t * 0.9 + r.saat) * 0.07 + r.zuckX, sin(t * 0.5 + r.saat) * 0.2, z.kopf + sin(ph * 0.5 + r.saat) * z.kopf) end
	local re, li = g.G_ArmR, g.G_ArmL
	local greif = sin(t * 2.2 + r.saat) * 0.13 + hieb
	if re then re.Transform = winkelCF(z.arm - nick * 0.6 + greif + sph * 0.16 * geh - r.zuckX, 0.08, 0) end
	if li then li.Transform = winkelCF(z.arm + 0.12 - nick * 0.6 - greif + hieb * 2 - sph * 0.16 * geh - r.zuckX, -0.08, 0) end
	for i = 1, 2 do
		local gelenk = if i == 1 then g.G_BeinR else g.G_BeinL
		if gelenk then
			local p = if i == 1 then ph else ph + PI
			local f = if i == 1 then z.humpel else 1
			local a = sin(p) * 0.55 * geh * f
			gelenk.Transform = neuCF(0, max(0, cos(p)) * 0.24 * geh * f * s, 0) * winkelCF(-a * rz, 0, a * rx * 0.7)
		end
	end
end

local function bewegen(r: Rec, dt: number, t: number, nah: boolean)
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
	end
	local d = pos - r.pos
	r.pos = pos
	if d.Magnitude > 12 then d = Vector3.zero end -- versetzt, nicht gelaufen
	local k = 1 - exp(-dt * 13)
	r.v += (d / dt - r.v) * k
	local dg = (gier - r.gier + PI) % ZWEIPI - PI
	r.gier = gier
	r.drehTempo += (dg / dt - r.drehTempo) * (1 - exp(-dt * 8))
	local lok = cf:VectorToObjectSpace(r.v) / s
	local lx, ly, lz = lok.X, lok.Y, lok.Z
	local tempo = sqrt(lx * lx + lz * lz)
	if r.inLuft then r.fall = max(r.fall, -d.Y / dt / s) end -- größtes Falltempo des Sprungs (ungeglättet)

	-- Abstand zum Boden (für Ducken, Sprung und Landung) – nur wenige Male je Sekunde getastet
	if t >= r.bodenAb then
		r.bodenAb = t + (if r.inLuft then 0.04 elseif nah then 0.1 else 0.3)
		local hit = workspace:Raycast(pos, Vector3.new(0, -9 * s, 0), strahl)
		r.boden = if hit then hit.Distance / s else nil
		local b = r.boden
		local luftJetzt = if b then b > STEHT + 0.55 else math.abs(ly) > 3 -- kein Boden gefunden (steht auf etwas anderem): nach dem Tempo
		if r.inLuft and not luftJetzt then
			-- Landung: einmal kräftig einfedern
			r.stauchV -= clamp(r.fall * 0.22, 0.8, 8)
		elseif luftJetzt and not r.inLuft then
			r.stauchV += 1.2
			r.fall = 4
		end
		r.inLuft = luftJetzt
	end

	r.luft += ((if r.inLuft then 1 else 0) - r.luft) * (1 - exp(-dt * 12))
	local b = r.boden
	local tiefSoll = if b and not r.inLuft then clamp(STEHT - b, 0, 0.65) else 0
	if tiefSoll < 0.06 then tiefSoll = 0 end
	r.tief += (tiefSoll - r.tief) * (1 - exp(-dt * 18))
	local rutschSoll = if r.tief > 0.28 and tempo > 19 then 1 else 0
	r.rutsch += (rutschSoll - r.rutsch) * (1 - exp(-dt * 14))

	-- Schrittlänge wächst mit dem Tempo, sonst wirbeln die kurzen Beine
	local zombie = r.art == "zombie"
	local schritt = if zombie then (2.3 + 0.1 * tempo) * GANG[r.zart].schritt else 2.6 + 0.2 * tempo
	r.phase += tempo * dt / schritt * ZWEIPI * (1 - 0.8 * r.luft)
	if r.phase > 1e4 then r.phase %= ZWEIPI end

	-- Feder für Stauchen, Rückstoß und Treffer-Zucken klingen ab
	local n = if dt > 0.035 then 3 else 1
	local h = min(dt, 0.1) / n
	for _ = 1, n do
		r.stauchV += (-240 * r.stauch - 19 * r.stauchV) * h
		r.stauch = clamp(r.stauch + r.stauchV * h, -0.3, 0.2)
	end
	r.stoss *= exp(-dt * 12)
	local ab = exp(-dt * 9)
	r.zuckX *= ab
	r.zuckZ *= ab
	local hum = r.hum
	if hum then
		local hp = hum.Health
		if hp < r.hp - 0.5 then
			r.zuckX = (math.random() - 0.35) * 0.34
			r.zuckZ = (if math.random() < 0.5 then -1 else 1) * (0.1 + math.random() * 0.12)
		end
		r.hp = hp
	end
	if t >= r.zielBis then r.ziel = 0 end
	r.nick += (r.ziel - r.nick) * (1 - exp(-dt * 12))

	-- Gesten: nur aus dem Stand, nur nah; Laufen, Zielen oder ein Treffer bricht sie ab
	if not zombie then
		if r.geste and r.geste ~= "jubel" and (tempo > 2 or t < r.zielBis or r.inLuft and r.geste ~= "tanz") then
			r.geste = nil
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

	if zombie then zombieStellen(r, t, lx, lz, tempo) else roboterStellen(r, t, lx, lz, tempo) end

	-- Blinzeln: Die Augen gehen kurz aus (bei Zombies flackern sie öfter)
	if nah and t >= r.blinkAb then
		r.blinkt = not r.blinkt
		for _, a in r.augen do a.Transparency = if r.blinkt then 1 else 0 end
		r.blinkAb = t + (if r.blinkt then 0.1 elseif math.random() < 0.2 then 0.12 elseif zombie then 1 + math.random() * 3 else 2.2 + math.random() * 4)
	end
end

-- ---------- Schüsse der anderen ----------
-- Der Server meldet jeden Schuss mit Start und Enden: Der Roboter dort ruckt zurück und schaut kurz in die Schussrichtung.
function G.schuss(von: any, nach: any)
	if typeof(von) ~= "Vector3" or type(nach) ~= "table" then return end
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
-- Blechteile kommen aus einem festen Vorrat: Form, Größe und Farbe vom echten Roboter, sie fliegen auseinander, rollen kurz und verblassen.
type Wrack = { teil: Part, start: number, bis: number, frei: boolean, fest: boolean }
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
	local w: Wrack = { teil = p, start = 0, bis = 0, frei = true, fest = false }
	table.insert(vorrat, w)
	return w
end

-- e = Meldung „kill“ vom Server. Gibt true zurück, wenn der Roboter in seine eigenen Teile zerfallen ist (sonst nimmt Waffe.luau einfache Brocken).
function G.zerfall(e: any): boolean
	if type(e) ~= "table" or typeof(e.pos) ~= "Vector3" then return false end
	local cam = workspace.CurrentCamera
	if not cam then return false end
	-- Wer den Abschuss gemacht hat, reißt die Faust hoch
	if type(e.taeter) == "string" and e.taeter ~= e.opfer then
		for _, r in liste do
			if r.name == e.taeter and r.art ~= "zombie" and not r.wegSeit then
				gesteSetzen(r, "jubel", os.clock())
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
	local anzahl = 0
	for i, q in best.brocken do
		if anzahl >= hoechstens then break end
		local w = wrackTeil(t)
		if not w then break end
		anzahl += 1
		local p = w.teil
		w.start, w.bis, w.frei, w.fest = t, t + DAUER + math.random() * 0.5, false, false
		p.Shape = if q:IsA("Part") then q.Shape else Enum.PartType.Block
		p.Size = q.Size * 0.92
		p.Color = q.Color
		p.Material = q.Material
		p.Transparency = 0
		p.CanCollide = false
		p.CFrame = q.CFrame
		p.Anchored = false
		local weg = q.Position - mitte
		weg = Vector3.new(weg.X + (math.random() - 0.5) * 1.2, 0, weg.Z + (math.random() - 0.5) * 1.2)
		if weg.Magnitude < 0.1 then weg = Vector3.new(0.5, 0, 0) end
		local kopf = i == 1
		p.AssemblyLinearVelocity = best.v * 0.35 + weg.Unit * (5 + math.random() * 11) + Vector3.new(0, (if kopf then (if e.kopf then 40 else 26) else 10) + math.random() * 12, 0)
		p.AssemblyAngularVelocity = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 26
	end
	return anzahl > 0
end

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
		offenAb = t + 0.25
		for i = #offen, 1, -1 do
			local o = offen[i]
			if t > o.bis or not o.figur.Parent or (o.figur:GetAttribute("Bauart") ~= nil and anmelden(o.figur)) then table.remove(offen, i) end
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
	local nahWeite = if Leistung.stufe >= 3 then 60 elseif Leistung.stufe == 2 then 42 else 28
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
		if nah or (nr + i) % 3 == 0 then
			-- Teile können nachgeladen werden: Gelenke dann neu einsammeln
			if t >= r.pruefAb then
				r.pruefAb = t + 2
				local g = r.g.G_Rumpf
				if g and not g.Parent then
					table.remove(liste, i)
					gekommen(r.figur)
					continue
				end
			end
			if r.figur == ich then r.stoss = max(r.stoss, Waffe.rueckstoss) end
			local d = min(r.rest, 0.2)
			r.rest = 0
			G.gerechnet += 1
			bewegen(r, d, t, nah)
		end
	end
end

function G.start()
	for _, kind in workspace:GetChildren() do gekommen(kind) end
	workspace.ChildAdded:Connect(gekommen)
	RunService.PreSimulation:Connect(G.bild)
end

return G
