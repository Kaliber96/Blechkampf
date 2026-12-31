--!strict
-- Granaten auf dem Rechner des Spielers: Taste halten holt aus und zeigt den Bogen (Wurfziel.luau), loslassen wirft; Arm und Waffe bewegt Wurfhand.luau. Der Server bekommt nur die Richtung und rechnet Bahn und Wirkung selbst (server/Granaten.luau).
-- Der Bogen hier kommt aus derselben Rechnung (ZmWaren.flug) und aus derselben Karte, darum landet die Granate dort, wo der Kreis liegt.
-- Dazu alles, was man von Granaten sieht und hört: Flug, Kälte, Feuer, Magnet und eingefrorene Zombies.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.ZmWaren)
local Mo = require(RS.Shared.ZmMoebel)
local Netz = require(RS.Shared.Netz)
local Ton = require(script.Parent.Ton)
local Leistung = require(script.Parent.Leistung)
local Zmbild = require(script.Parent.Zmbild)
local Orte = require(script.Parent.ZmOrte)
local Hand = require(script.Parent.Wurfhand)
local Ziel = require(script.Parent.Wurfziel)
local Effekte = require(script.Parent.Effekte)

local B = {}
local spieler = Players.LocalPlayer
B.zielt = false
B.explosion = nil :: ((Vector3, number) -> ())? -- Main.client: Waffe.explosion
B.feuer = nil :: ((Vector3, number, number) -> ())? -- Main.client: Waffe.brandfeld
B.darf = nil :: (() -> boolean)? -- im Spiel, kein Menü offen?
B.hinweis = nil :: (() -> ())? -- es wird schon eine Weile gezielt: So bricht man ab (Main.client)
B.werfer = nil :: ((any) -> Model?)? -- Figur zur Nummer eines Spielers; lässt sie gleich werfen (Regung.luau)
local WEG = CFrame.new(0, -500, 0)
local PARK = CFrame.new(0, 20000, 0) -- hier warten Granaten aus zusammengehängten Teilen auf den nächsten Wurf

local function neu(klasse: string, e: { [string]: any }, eltern: Instance?): any
	local i: any = Instance.new(klasse)
	for k, v in e do i[k] = v end
	if eltern then i.Parent = eltern end
	return i
end
local function ordner(): Instance return workspace:FindFirstChild("Effekte") or workspace end
local function luft(name: string, e: { [string]: any }): Part
	local p: Part = neu("Part", { Name = name, Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, CFrame = WEG })
	for k, v in e do (p :: any)[k] = v end
	p.Parent = ordner()
	return p
end
local function auge(): Vector3?
	local f = spieler.Character
	local w, h = f and f:FindFirstChild("HumanoidRootPart"), f and f:FindFirstChildOfClass("Humanoid")
	return if w and w:IsA("BasePart") and h and h.Health > 0 then w.Position + Vector3.new(0, 1.45, 0) else nil
end

-- ---------- Zielen und werfen ----------
-- Gedrückt halten: Die Hand holt die Granate, holt aus, und der Bogen steht. Loslassen wirft. Wer nur tippt, wirft gleich, mit derselben Bewegung in schnell.
local strahl = Ziel.strahl
local letzter = -9
local seit = 0 -- seit wann gedrückt
local gemeldet = false -- der Server weiß, dass der Arm oben ist
local erklaert = false
local weggezogen = false -- Handy: Finger weit vom Knopf, Loslassen bricht ab
local ab: any = nil -- der Wurf, der gerade aus der Hand geht: { r, art }
local function blick(): Vector3?
	if B.blick then return B.blick end -- ohne Rückstoß, Rütteln und Schwung der Kamera (setzt Main.client)
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.LookVector else nil
end
B.blick = nil :: Vector3?
local function hilft(): boolean
	local e = if Orte.eingabe then Orte.eingabe() else "tastatur"
	return e == "pad" or e == "touch"
end
function B.bahn(): ({ Vector3 }?, W.Granate?)
	local von, r = auge(), Ziel.richtung or blick()
	local g = W.GRANATE[(Orte.vorrat())]
	if not von or not r or not g then return nil, nil end
	return Ziel.rechnen(von, r, g).l, g
end
local function melden(an: boolean)
	if an == gemeldet then return end
	gemeldet = an
	Netz.holen("Aktion"):FireServer("zmHalten", an)
end
function B.halten() -- Taste gedrückt
	if B.zielt or (B.darf and not B.darf()) or not auge() then return end
	local art, n = Orte.vorrat()
	if not W.GRANATE[art] then return end
	if n <= 0 then
		Ton.ton("leer", 1, 0.5)
		return
	end
	if not Hand.start(art) then return end -- der letzte Tipp fliegt erst noch
	B.zielt, seit, weggezogen, erklaert = true, os.clock(), false, false
	Ziel.beginn()
	melden(true) -- die anderen sehen den Arm hochgehen, auch wenn gleich losgelassen wird
end
function B.lassen() -- losgelassen: werfen
	if not B.zielt then return end
	if weggezogen then
		B.abbrechen()
		return
	end
	B.zielt = false
	Hand.los()
end
function B.abbrechen()
	B.zielt, weggezogen = false, false
	Hand.ab()
	Ziel.weg()
	melden(false)
end
-- Handy: Der Finger ist weit vom Knopf weg (oder wieder da)
function B.wegziehen(ja: boolean)
	if not B.zielt or ja == weggezogen then return end
	weggezogen = ja
	Hand.senken(ja)
end
-- Hat die Hand gerade zu tun? Dann zielt die Waffe nicht
function B.wirft(): boolean return Hand.sperrt() end

local PAUSE = W.WURF_PAUSE + 0.05 -- ein wenig länger als auf dem Server: Kommen zwei Bitten dichter an als abgeschickt, ginge die zweite sonst verloren
Hand.darf = function(): boolean return os.clock() - letzter >= PAUSE end
Hand.klang = function(name: string, tempo: number, laut: number) Ton.ton(name, tempo, laut) end
-- Der Schwung beginnt: Jetzt geht die Richtung an den Server. Bis die Hand aufgeht, ist die Antwort meist schon da
Hand.senden = function(): boolean
	local von = auge()
	local art, n = Orte.vorrat()
	local g = W.GRANATE[art]
	local b = blick()
	if not von or not b or not g or n <= 0 or art ~= Hand.art or (B.darf and not B.darf()) then
		Ziel.weg()
		melden(false)
		return false
	end
	local r = Ziel.richtung or b
	letzter = os.clock()
	Orte.vorratSetzen(art, n - 1)
	gemeldet = false -- den Arm nimmt der Server mit dem Wurf selbst herunter
	ab = { r = r, art = art, bis = os.clock() + 1.5 }
	Netz.holen("Aktion"):FireServer("zmWurf", r)
	Ziel.weg()
	return true
end

-- ---------- Flug ----------
-- Eine Granate fliegt die Punkte des Servers ab. Die eigene startet sofort aus der Hand, auf der selbst gerechneten Bahn; kommt die Antwort des Servers,
-- gleitet sie in einer halben Sekunde auf dessen Bahn und dessen Uhr. Das Ziel ist immer das des Servers.
type Weg = { { t: number, p: Vector3 } }
type Flug = {
	m: Model, art: string, weg: Weg, dauer: number, von: number, echt: boolean, bis: number,
	ab: Vector3, abSeit: number, abDauer: number, uhr: number, -- Abstand von der Bahn und von der Uhr, klingen ab
	stoss: { W.Stoss }, naechster: number, wx: number, wy: number, p: Vector3?, trail: Trail?,
}
local fluege: { Flug } = {}
local eigen: Flug? = nil
local wartet: any = nil -- Antwort des Servers, die vor dem Öffnen der Hand kam
local flugLager: { [string]: { Model } } = {}
local SCHWEIF: { [string]: { a: Color3, b: Color3, lang: number, dick: number, glut: number } } = {
	splitter = { a = Color3.fromRGB(255, 196, 150), b = Color3.fromRGB(120, 116, 112), lang = 0.34, dick = 0.3, glut = 0.2 },
	kaelte = { a = Color3.fromRGB(232, 250, 255), b = Color3.fromRGB(120, 206, 255), lang = 0.55, dick = 0.5, glut = 0.5 },
	brand = { a = Color3.fromRGB(255, 224, 130), b = Color3.fromRGB(226, 70, 24), lang = 0.45, dick = 0.46, glut = 0.8 },
	magnet = { a = Color3.fromRGB(236, 190, 255), b = Color3.fromRGB(120, 50, 230), lang = 0.5, dick = 0.36, glut = 0.8 },
	flick = { a = Color3.fromRGB(214, 255, 232), b = Color3.fromRGB(50, 200, 130), lang = 0.45, dick = 0.42, glut = 0.6 },
	stoss = { a = Color3.fromRGB(206, 224, 255), b = Color3.fromRGB(70, 110, 240), lang = 0.3, dick = 0.5, glut = 0.7 },
}
local function weich(x: number): number
	local c = math.clamp(x, 0, 1)
	return c * c * (3 - 2 * c)
end
local function wegAus(punkte: { Vector3 }, stoss: { W.Stoss }?): (Weg, number)
	local l: Weg = {}
	for i, p in punkte do l[i] = { t = (i - 1) * W.BAHN_TAKT, p = p } end
	for _, s in stoss or {} do table.insert(l, { t = s.t, p = s.p }) end -- sonst schnitte sie jede Ecke ab
	table.sort(l, function(a: any, b: any): boolean return a.t < b.t end)
	return l, (#punkte - 1) * W.BAHN_TAKT
end
local function stelle(w: Weg, t: number): Vector3
	for i = 2, #w do
		local b = w[i]
		if t <= b.t then
			local a = w[i - 1]
			return if b.t - a.t < 1e-5 then b.p else a.p:Lerp(b.p, math.clamp((t - a.t) / (b.t - a.t), 0, 1))
		end
	end
	return w[#w].p
end
local function flugModell(art: string): (Model, Trail?)
	local vor = flugLager[art]
	local m = if vor then table.remove(vor) else nil
	if m and m.Parent then return m, m:FindFirstChildWhichIsA("Trail", true) end
	local neuM = Mo.bild("granate", art)
	neuM.Name = "Granate"
	neuM:ScaleTo(0.62)
	local griff = Hand.fest(neuM)
	local s = SCHWEIF[art]
	local a, b = neu("Attachment", { Position = Vector3.new(0, s.dick / 2, 0) }, griff), neu("Attachment", { Position = Vector3.new(0, -s.dick / 2, 0) }, griff)
	local t = neu("Trail", {
		Attachment0 = a, Attachment1 = b, FaceCamera = true, LightInfluence = 0, LightEmission = s.glut, Enabled = false,
		Color = ColorSequence.new(s.a, s.b), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.4, 0.6), NumberSequenceKeypoint.new(1, 1) }),
		WidthScale = NumberSequence.new(1, 0.15), MinLength = 0.15,
	}, griff)
	return neuM, t
end
local function ablegen(f: Flug)
	if f.trail then f.trail.Enabled = false end
	if not f.m.Parent then return end
	f.m:PivotTo(PARK)
	local l = flugLager[f.art] or {}
	flugLager[f.art] = l
	if #l < 4 then table.insert(l, f.m) else f.m:Destroy() end
end
local function fliegen(art: string, punkte: { Vector3 }, stoss: { W.Stoss }, start: Vector3?, echt: boolean): Flug?
	if not W.GRANATE[art] or #punkte < 2 then return nil end
	local m, trail = flugModell(art)
	local weg, dauer = wegAus(punkte, stoss)
	local jetzt = os.clock()
	local von = start or punkte[1]
	m:PivotTo(CFrame.new(von))
	m.Parent = ordner()
	if trail then
		trail.Lifetime = SCHWEIF[art].lang * (if Leistung.stufe <= 1 then 0.6 else 1)
		trail:Clear()
		trail.Enabled = true
	end
	local f: Flug = {
		m = m, art = art, weg = weg, dauer = dauer, von = jetzt, echt = echt, bis = jetzt + dauer + (if echt then 0 else 1.2), ab = von - punkte[1], abSeit = jetzt, abDauer = 0.32, uhr = 0,
		stoss = stoss, naechster = 1, wx = math.random() * 6, wy = 0, p = nil, trail = trail,
	}
	table.insert(fluege, f)
	return f
end
-- Der Server hat geantwortet: Bahn und Uhr übernehmen, ohne dass das Bild springt
local function uebernehmen(f: Flug, punkte: { Vector3 }, stoss: { W.Stoss }, ankunft: number)
	local jetzt = os.clock()
	local hier = f.p or f.m:GetPivot().Position
	local tHier = jetzt - f.von
	f.weg, f.dauer = wegAus(punkte, stoss)
	f.stoss = stoss
	f.uhr = math.clamp(tHier - (jetzt - ankunft), -0.35, 0.6) -- so weit ist das Bild dem Server voraus
	f.von, f.echt, f.bis = ankunft, true, ankunft + f.dauer
	f.ab = hier - stelle(f.weg, math.max(0, jetzt - ankunft + f.uhr))
	f.abSeit, f.abDauer = jetzt, math.max(0.4, math.abs(f.uhr) * 2.2)
end
Hand.fliegt = function(ort: Vector3)
	local w, a = wartet, ab
	ab, wartet = nil, nil
	if not a then return end
	if w then
		local f = fliegen(a.art, w.punkte, w.stoss, ort, true)
		if f then -- die Antwort war schneller als die Hand: das Bild holt auf
			f.von, f.bis = w.da, w.da + f.dauer
			f.uhr = -(os.clock() - w.da)
			f.abDauer = 0.4
		end
		return
	end
	local von, g = auge(), W.GRANATE[a.art]
	if not von or not g then return end
	local b = Ziel.rechnen(von, a.r, g)
	eigen = fliegen(a.art, b.l, b.stoss, ort, false)
end
-- Aufprall unterwegs: kurzes Klacken, auf „Mittel“ und „Hoch“ ein Funke
local function aufprall(f: Flug, s: W.Stoss)
	local g = W.GRANATE[f.art]
	if g.aufschlag then return end -- die geht dort hoch
	Ton.ton("fx_blech", 0.9 + math.random() * 0.25, math.max(0.12, 0.5 - 0.1 * f.naechster), s.p, 45)
	if Leistung.stufe >= 2 and f.naechster <= 2 then Effekte.funken(s.p, g.farbe, 0.28) end
end
local function flugBild(jetzt: number, dt: number)
	for i = #fluege, 1, -1 do
		local f = fluege[i]
		if jetzt >= f.bis or not f.m.Parent then
			ablegen(f)
			if eigen == f then eigen = nil end
			table.remove(fluege, i)
			continue
		end
		local rest = 1 - weich((jetzt - f.abSeit) / f.abDauer)
		local t = math.clamp(jetzt - f.von + f.uhr * rest, 0, f.dauer)
		local p = stelle(f.weg, t) + f.ab * rest
		while f.stoss[f.naechster] and t >= f.stoss[f.naechster].t do
			if t - f.stoss[f.naechster].t < 0.12 then aufprall(f, f.stoss[f.naechster]) end
			f.naechster += 1
		end
		-- Sie dreht sich so schnell, wie sie fliegt, und liegt still, wenn sie liegt
		local tempo = if f.p and dt > 0 then (p - f.p).Magnitude / dt else 30
		f.wx += math.min(tempo, 60) * 0.2 * dt
		f.wy += math.min(tempo, 60) * 0.09 * dt
		f.p = p
		f.m:PivotTo(CFrame.new(p) * CFrame.Angles(f.wx, f.wy, 0))
	end
end

-- ---------- Wirkung ----------
local zeitlich: { { t: Instance, bis: number, tun: ((number) -> ())? } } = {}
local function kurz(t: Instance, sek: number, tun: ((number) -> ())?) table.insert(zeitlich, { t = t, bis = os.clock() + sek, tun = tun }) end
local function kaelte(pos: Vector3, r: number, sek: number)
	Zmbild.welle(pos + Vector3.new(0, 0.1, 0), r, Color3.fromRGB(190, 240, 255), 0.5)
	Effekte.funken(pos + Vector3.new(0, 0.6, 0), Color3.fromRGB(214, 246, 255), r * 0.42)
	Effekte.blitzlicht(pos + Vector3.new(0, 1, 0), Color3.fromRGB(150, 226, 255), 26, 0.45)
	Effekte.splitter(pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(214, 246, 255), if Leistung.stufe >= 3 then 8 else 4)
	Ton.ton("schild", 1.5, 0.9, pos, 90)
	Ton.ton("rk_dampf", 1.5, 0.5, pos, 70)
	-- Eiszacken schießen aus dem Boden und schmelzen
	local n = if Leistung.stufe <= 1 then 6 elseif Leistung.stufe == 2 then 12 else 20
	for i = 1, n do
		local w, d = i * 2.4, r * math.sqrt(i / n) * 0.9
		local boden = strahl(pos + Vector3.new(math.cos(w) * d, 1.5, math.sin(w) * d), Vector3.new(0, -5, 0))
		if not boden then continue end
		local h = 1.2 + (i * 7 % 5) * 0.45
		local lage = CFrame.new(boden) * CFrame.Angles(math.sin(i) * 0.3, w, math.cos(i * 2) * 0.3)
		local p = luft("Eiszacke", { Material = Enum.Material.Ice, Color = Color3.fromRGB(190, 236, 255), Transparency = 0.15, Size = Vector3.new(0.7, h, 0.7) })
		kurz(p, sek, function(rest)
			local f = math.clamp((sek - rest) / 0.15, 0, 1) * math.clamp(rest / 1, 0, 1)
			p.CFrame = lage * CFrame.new(0, h * (f - 0.5), 0)
		end)
	end
end
local function magnet(pos: Vector3, sek: number)
	local m = Mo.bild("granate", "magnet")
	m.Name = "Magnet"
	m:ScaleTo(1.1)
	m.Parent = ordner()
	local puls = 0
	Ton.ton("rk_emp", 0.8, 0.7, pos, 90)
	Effekte.blitzlicht(pos + Vector3.new(0, 1, 0), Color3.fromRGB(178, 92, 255), 22, 0.4)
	Effekte.ring(pos + Vector3.new(0, 0.12, 0), Color3.fromRGB(206, 140, 255), 18, 0.45)
	kurz(m, sek, function(rest)
		m:PivotTo(CFrame.new(pos + Vector3.new(0, 1.6 + 0.2 * math.sin(rest * 5), 0)) * CFrame.Angles(0, rest * (4 + (sek - rest) * 1.5), 0))
		if rest < sek - puls then
			puls += 1
			Zmbild.welle(pos + Vector3.new(0, 0.1, 0), 9, Color3.fromRGB(178, 92, 255), 0.8)
			Ton.ton("geladen", 0.6 + puls * 0.12, 0.35, pos, 60)
		end
	end)
end
function B.effekt(art: string, e: any)
	if type(e) ~= "table" then return end
	if art == "zmGranate" and type(e.punkte) == "table" then
		if #e.punkte < 2 or typeof(e.punkte[1]) ~= "Vector3" then return end
		local stoss = if type(e.stoss) == "table" then e.stoss else {}
		if e.id == spieler.UserId and ab then
			if os.clock() < ab.bis then wartet = { punkte = e.punkte, stoss = stoss, da = os.clock() } end -- die Hand ist noch zu
		elseif e.id == spieler.UserId and eigen then
			uebernehmen(eigen, e.punkte, stoss, os.clock())
			eigen = nil
		else
			local figur: Model? = if B.werfer then B.werfer(e.id) else nil
			local faust: Instance? = if figur then figur:FindFirstChild("FaustL", true) else nil
			local start = if faust and faust:IsA("BasePart") and (faust.Position - e.punkte[1]).Magnitude < 5 then faust.Position else nil
			fliegen(tostring(e.art), e.punkte, stoss, start, true)
			Ton.ton("vorbei", 0.62, 0.35, e.punkte[1], 40)
		end
	elseif art == "zmVorrat" and type(e.n) == "number" then
		Orte.vorratSetzen(tostring(e.art), e.n)
	elseif art == "zmWirkung" and typeof(e.pos) == "Vector3" and W.GRANATE[e.art] then
		local r, sek = tonumber(e.r) or 10, tonumber(e.sek) or 0
		if e.art == "splitter" then
			if B.explosion then B.explosion(e.pos, r) end
			Effekte.splitter(e.pos + Vector3.new(0, 0.4, 0), Color3.fromRGB(255, 214, 140), if Leistung.stufe >= 3 then 9 else 4)
		elseif e.art == "kaelte" then
			kaelte(e.pos, r, sek)
		elseif e.art == "brand" then
			-- Sie zerplatzt: Blitz, Ring aus Hitze und spritzende Glut, dann brennt der Boden
			Effekte.funken(e.pos + Vector3.new(0, 0.6, 0), Color3.fromRGB(255, 196, 96), r * 0.5)
			Effekte.blitzlicht(e.pos + Vector3.new(0, 1, 0), Color3.fromRGB(255, 140, 50), 26, 0.4)
			Effekte.ring(e.pos + Vector3.new(0, 0.15, 0), Color3.fromRGB(255, 170, 80), r * 2, 0.4)
			Effekte.splitter(e.pos + Vector3.new(0, 0.5, 0), Color3.fromRGB(255, 130, 40), if Leistung.stufe >= 3 then 8 else 4)
			if B.feuer then B.feuer(e.pos, r, sek) end
			Ton.ton("rk_feuer", 1, 0.8, e.pos, 90)
		elseif e.art == "magnet" then
			magnet(e.pos, sek)
		elseif e.art == "flick" then
			-- grüner Dunst, der einmal hochsteigt
			Zmbild.welle(e.pos + Vector3.new(0, 0.1, 0), r, Color3.fromRGB(80, 232, 160), 0.8)
			Effekte.funken(e.pos + Vector3.new(0, 0.8, 0), Color3.fromRGB(150, 255, 200), r * 0.4)
			Effekte.blitzlicht(e.pos + Vector3.new(0, 1.5, 0), Color3.fromRGB(80, 232, 160), 24, 0.6)
			Ton.ton("rk_dampf", 1.4, 0.6, e.pos, 80)
			Ton.ton("medaille", 1.3, 0.4, e.pos, 60)
		elseif e.art == "stoss" then
			-- Druckwelle: zwei Ringe hintereinander, kaum Funken
			Zmbild.welle(e.pos + Vector3.new(0, 0.1, 0), r, Color3.fromRGB(150, 190, 255), 0.35)
			Effekte.ring(e.pos + Vector3.new(0, 0.3, 0), Color3.fromRGB(200, 220, 255), r * 2, 0.3)
			Effekte.blitzlicht(e.pos + Vector3.new(0, 1, 0), Color3.fromRGB(110, 160, 255), 24, 0.25)
			Ton.ton("rk_druck", 1.3, 0.8, e.pos, 100)
		end
	end
end

-- ---------- Eingefrorene Zombies ----------
-- Der Server setzt das Merkmal „Eis“ an die Figur; hier bekommt sie dafür eine Hülle aus Eis (aus dem Vorrat)
local huellen: { [Instance]: Part } = {}
local lager: { Part } = {}
local eisAb = 0
local function eisBild(jetzt: number)
	if jetzt < eisAb then return end
	eisAb = jetzt + 0.15
	for m, h in huellen do
		if not m.Parent or not m:GetAttribute("Eis") then
			h.CFrame = WEG
			table.insert(lager, h)
			huellen[m] = nil
		end
	end
	for _, m in workspace:GetChildren() do
		if not m:IsA("Model") or not m:GetAttribute("Eis") or huellen[m] then continue end
		local w = m.PrimaryPart
		if not w then continue end
		local h = table.remove(lager)
		if not h or not h.Parent then h = luft("Eishuelle", { Material = Enum.Material.Ice, Color = Color3.fromRGB(196, 238, 255), Transparency = 0.42 }) end
		local p = h :: Part
		p.Size = Vector3.new(2.9, 4.7, 2.7)
		p.CFrame = w.CFrame * CFrame.Angles(0, 0.4, 0)
		huellen[m] = p
	end
end

-- ---------- Andere holen aus ----------
-- Der Server setzt das Merkmal „Ausholen“ (Sorte) an die Figur: Sie hebt den Arm (Regung.luau), und in der Faust sitzt die Granate
local inFaust: { [Instance]: { m: Model, art: string, faust: BasePart } } = {}
local faustAb = 0
local function faustBild(jetzt: number)
	if jetzt >= faustAb then
		faustAb = jetzt + 0.1
		for figur, x in inFaust do
			if figur.Parent and figur:GetAttribute("Ausholen") == x.art and x.faust.Parent then continue end
			x.m:Destroy()
			inFaust[figur] = nil
		end
		for _, sp in Players:GetPlayers() do
			local c = sp.Character
			if sp == spieler or not c or inFaust[c] then continue end
			local art = c:GetAttribute("Ausholen")
			if type(art) ~= "string" or not W.GRANATE[art] then continue end
			local faust = c:FindFirstChild("FaustL", true)
			if not faust or not faust:IsA("BasePart") then continue end
			local m = Mo.bild("granate", art)
			m.Name = "Faustgranate"
			m:ScaleTo(0.55)
			Hand.fest(m)
			m.Parent = ordner()
			inFaust[c] = { m = m, art = art, faust = faust }
		end
	end
	for _, x in inFaust do x.m:PivotTo(x.faust.CFrame * CFrame.new(0, -0.34, 0)) end
end

local letzterTakt = 0
function B.takt()
	local jetzt = os.clock()
	local dt = math.clamp(jetzt - letzterTakt, 0, 0.1)
	letzterTakt = jetzt
	if B.zielt or Hand.halt() then
		local von, r = auge(), blick()
		local art = Orte.vorrat()
		local g = W.GRANATE[art]
		if (B.darf and not B.darf()) or not von or not r or not g or art ~= Hand.art then
			B.abbrechen()
		elseif jetzt - seit > 0.1 or not B.zielt then
			-- Erst nach einem Augenblick: Wer nur tippt, sieht keinen Bogen aufblitzen
			local _, bahn = Ziel.zielen(dt, von, r, g, hilft())
			if weggezogen then
				Ziel.weg()
			elseif B.zielt or Ziel.sichtbar() then
				local cam = workspace.CurrentCamera
				Ziel.zeigen(dt, bahn, g, if cam then (cam.CFrame * Hand.handLage()).Position + Vector3.new(0, 0.12, 0) else nil)
			end
			if B.zielt then
				melden(not weggezogen)
				if jetzt - seit > 0.6 and not erklaert then
					erklaert = true
					if B.hinweis then B.hinweis() end
				end
			end
		end
	else -- Losgelassen, und noch vor dem Schwung ging das Menü auf oder die Runde war vorbei: aufräumen
		Ziel.weg()
		melden(false)
	end
	if ab and not Hand.aktiv() then
		-- Menü auf oder Runde vorbei, bevor die Hand aufging: Geworfen ist sie trotzdem, also fliegt sie auch
		if wartet then fliegen(ab.art, wartet.punkte, wartet.stoss, nil, true) end
		ab, wartet = nil, nil
	end
	flugBild(jetzt, dt)
	faustBild(jetzt)
	for i = #zeitlich, 1, -1 do
		local z = zeitlich[i]
		local rest = z.bis - jetzt
		if rest <= 0 or not z.t.Parent then
			z.t:Destroy()
			table.remove(zeitlich, i)
		elseif z.tun then
			z.tun(rest)
		end
	end
	eisBild(jetzt)
end
function B.zahlen(): (number, number) return #fluege, #zeitlich end -- (für die Prüfungen)

function B.start()
	Netz.holen("Effekt").OnClientEvent:Connect(B.effekt)
	RunService:BindToRenderStep("BlechduellWurf", Enum.RenderPriority.Last.Value, B.takt)
end

return B
