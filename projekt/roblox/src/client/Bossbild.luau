--!strict
-- Bosse zeigen: Jeder Spieler baut die Gestalt selbst (BossBau.bild) und rechnet die Bewegung selbst, weich und in jedem Bild. Der Server schickt nur, was der
-- Boss gerade tut (Effekt „bosstat“: Name, Warnzeit, Dauer, Lücke) und wo seine Wurzel ist. Die Trefferflächen gehen mit dem Bild mit.
-- Wie sich ein Boss bewegt, steht in Bossregung1.luau bis Bossregung4.luau; hier ist das Gerüst: Federn, Gelenke, Teile, Umbau, Zerfall.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local Netz = require(RS.Shared.Netz)
local BB = require(RS.Shared.BossBau)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local FX = require(script.Parent.Bosseffekt)
local Flaeche = require(script.Parent.Bossflaeche)
local Bosston = require(script.Parent.Bosston)
local Ton = require(script.Parent.Ton)

local B = {}
B.REGUNG = {} :: { [string]: (any, number) -> () }
for _, r in { require(script.Parent.Bossregung1), require(script.Parent.Bossregung2), require(script.Parent.Bossregung3), require(script.Parent.Bossregung4) } :: { { [string]: (any, number) -> () } } do
	for id, f in r do B.REGUNG[id] = f end
end
local bosse: { [any]: any } = {}
B.liste = bosse -- für die Prüfungen
local MITTE = CFrame.new()
local FAHRT = { saegebahn = true, sturzflug = true, ueberflug = true } :: { [string]: boolean } -- Taten, bei denen er eine Strecke entlangrast
local KERN_ZU, KERN_AUF = Color3.fromRGB(60, 140, 138), Color3.fromRGB(150, 255, 244)

-- ---------- Federn ----------
-- Alles läuft durch Federn: Sie holen aus, schwingen nach und springen nie. f = Schwingungen je Sekunde, d = Dämpfung (1 = ohne Nachschwingen)
local Boss = {}
Boss.__index = Boss
function Boss.feder(b: any, name: string, ziel: number, f: number, d: number): number
	local x = b.federn[name]
	if not x then
		x = { x = ziel, v = 0 }
		b.federn[name] = x
		return ziel
	end
	local w = 2 * math.pi * f
	local rest = b.dt
	while rest > 1e-5 do -- kleine Schritte: bleibt auch bei 15 Bildern je Sekunde ruhig
		local h = math.min(rest, 0.012)
		x.v += (w * w * (ziel - x.x) - 2 * d * w * x.v) * h
		x.x += x.v * h
		rest -= h
	end
	return x.x
end
function Boss.stoss(b: any, name: string, v: number)
	local x = b.federn[name]
	if x then x.v += v end
end
-- Was tut er gerade? Abschnitt („warn“, „schlag“, „luecke“ oder nil), Anteil 0 … 1, Sekunden darin
function Boss.lage(b: any): (string?, number, number)
	local a = b.akt
	if not a then return nil, 0, 0 end
	local t = b.jetzt - a.von
	if t < a.warn then return "warn", t / a.warn, t end
	t -= a.warn
	if t < a.dauer then return "schlag", t / a.dauer, t end
	t -= a.dauer
	if t < a.luecke then return "luecke", t / a.luecke, t end
	return nil, 0, 0
end
-- einmal je Tat und Schlüssel wahr (für Töne und Effekte)
function Boss.einmal(b: any, key: string): boolean
	local a = b.akt
	if not a or a.schon[key] then return false end
	a.schon[key] = true
	return true
end
function Boss.klang(b: any, name: string, laut: number?, tempo: number?) Bosston.klang(name, b.fuss.Position + Vector3.new(0, 4, 0), laut, tempo) end
-- Welt-Lage eines Gelenks aus dem letzten Bild
function Boss.ort(b: any, name: string): CFrame return b.welt[b.plan.nr[name]] or b.fuss end
-- Gelenk fliegt frei davon (Tod, Umbau): cf wird ab jetzt selbst gerechnet
function Boss.los(b: any, name: string, v: Vector3, w: Vector3, hoch: number?)
	local i = b.plan.nr[name]
	if i and not b.frei[i] then b.frei[i] = { cf = b.welt[i], v = v, w = w, hoch = hoch or 0.6, ruht = false } end
end

-- ---------- Aufbau ----------
local function teileNeu(b: any)
	if b.modell then b.modell:Destroy() end
	b.stufe = Leistung.stufe
	b.modell, b.teile = BB.bild(b.id, b.stufe)
	b.liste, b.cfs = table.create(#b.teile), table.create(#b.teile, MITTE)
	for i, x in b.teile do b.liste[i] = x.t end
	b.modell.Parent = Effekte.bausteine.ordner()
	b.sicht = {}
end

local function neu(figur: Model, nr: any, id: string): any
	local plan = BB.plan(id)
	local wurzel = figur.PrimaryPart
	if not wurzel then return nil end
	local b: any = setmetatable({ nr = nr, id = id, figur = figur, wurzel = wurzel, plan = plan, federn = {}, J = {}, W = {}, welt = {}, frei = {}, truemmer = {}, akt = nil, phase = figur:GetAttribute("Phase") or 1,
		t = 0, dt = 0, jetzt = os.clock(), v = Vector3.zero, tempo = 0, wende = 0, dreh = 0, schritt = 0, hoch = plan.hoehe, offen = 0, sicht = {}, toene = {}, blickY = 0,
		seit = os.clock(), auftritt = 0, nahAb = 0, armAb = {} }, Boss)
	for _, z in plan.zonen do
		local arm = BB.arm(z.name)
		if arm and figur:GetAttribute("Arm_" .. arm) == 4 then b.armAb[arm] = -100 end
	end
	b.fuss = wurzel.CFrame * CFrame.new(0, -BB.FUSS, 0)
	b.zeigPos, b.altPos = b.fuss.Position, b.fuss.Position
	b.zonen = {}
	for i, z in plan.zonen do
		for _, t in figur:GetChildren() do
			local g = t:FindFirstChild("Zone" .. i)
			if g and g:IsA("Motor6D") then table.insert(b.zonen, { g = g, j = z.j, cf = z.cf, invers = g.C0:Inverse() }) end
		end
	end
	b.anzahlZonen = #b.zonen
	teileNeu(b)
	bosse[nr] = b
	return b
end

local wartend: { [any]: any } = {} -- „bossda“ kam vor der Figur an
local suchAb = 0
local function suchen(jetzt: number)
	if jetzt < suchAb then return end
	suchAb = jetzt + 0.4
	for _, m in workspace:GetChildren() do
		if m:IsA("Model") then
			local nr = m:GetAttribute("BossNr")
			if nr ~= nil and not bosse[nr] and m.PrimaryPart and BB.PLAENE[m:GetAttribute("Boss") :: string] then
				local b = neu(m, nr, m:GetAttribute("Boss") :: string)
				local w = wartend[nr]
				if b and w and jetzt - w.seit < w.sek then b.auftritt, b.seit = w.sek, w.seit end
				wartend[nr] = nil
			end
		end
	end
end

local function wegraeumen(nr: any)
	local b = bosse[nr]
	if not b then return end
	bosse[nr] = nil
	for _, s in b.toene do s:Destroy() end
	b.modell:Destroy()
	for _, x in b.truemmer do x.t:Destroy() end
end
B.wegraeumen = wegraeumen

-- ---------- Teile und Trümmer ----------
-- Was es in der neuen Phase nicht mehr gibt (Panzerplatten), fliegt als Trümmer davon (eigene Flugbahn, keine Physik)
local function absprengen(b: any, alt: number, neue: number)
	for i, x in b.teile do
		if x.d.ph and BB.phaseDa(x.d.ph, alt) and not BB.phaseDa(x.d.ph, neue) and x.t.Parent then
			local cf: CFrame = b.cfs[i]
			local aus = cf.Position - (b.fuss.Position + Vector3.new(0, b.hoch, 0))
			aus = if aus.Magnitude > 0.1 then aus.Unit else Vector3.yAxis
			local t = x.t:Clone()
			t.Parent = Effekte.bausteine.ordner()
			table.insert(b.truemmer, { t = t, cf = cf, v = aus * (13 + math.random() * 9) + Vector3.new(0, 12 + math.random() * 8, 0), w = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14, bis = b.jetzt + 2.2 + math.random() * 0.6, boden = b.fuss.Position.Y })
		end
	end
	FX.funken(b.fuss.Position + Vector3.new(0, b.hoch, 0), Vector3.yAxis, 26)
	FX.staub(b.fuss.Position, 9, 12)
end
local function flugSchritt(x: any, dt: number, hoch: number)
	x.v += Vector3.new(0, -58 * dt, 0)
	local p = x.cf.Position + x.v * dt
	if p.Y < x.boden + hoch and x.v.Y < 0 then
		p = Vector3.new(p.X, x.boden + hoch, p.Z)
		if x.v.Y < -7 then
			x.v = Vector3.new(x.v.X * 0.6, -x.v.Y * 0.34, x.v.Z * 0.6)
			x.w *= 0.6
		else
			x.v, x.w = Vector3.new(x.v.X, 0, x.v.Z) * math.max(0, 1 - 4 * dt), x.w * math.max(0, 1 - 6 * dt)
		end
	end
	x.cf = CFrame.new(p) * CFrame.Angles(x.w.X * dt, x.w.Y * dt, x.w.Z * dt) * x.cf.Rotation
end
local function truemmerBild(b: any, dt: number)
	for i = #b.truemmer, 1, -1 do
		local x = b.truemmer[i]
		flugSchritt(x, dt, 0.25)
		x.t.CFrame = x.cf
		local rest = x.bis - b.jetzt
		x.t.Transparency = math.clamp(1 - rest / 0.4, 0, 1)
		if rest <= 0 then
			x.t:Destroy()
			table.remove(b.truemmer, i)
		end
	end
end

-- Welche Teile gerade zu sehen sind, und in welcher Farbe Kern, Augen und Glut leuchten
local HEISS = Color3.fromRGB(255, 104, 40)
local GLUT2: { [string]: Color3 } = { koenig = Color3.fromRGB(255, 196, 70), saege = Color3.fromRGB(255, 132, 46), magnet = Color3.fromRGB(214, 240, 255), hornisse = Color3.fromRGB(96, 214, 255),
	ofen = Color3.fromRGB(255, 198, 84), drache = Color3.fromRGB(255, 214, 96), titan = Color3.fromRGB(255, 120, 220), waechter = Color3.fromRGB(255, 190, 96) }
B.GLUT2 = GLUT2
local function farben(b: any)
	local zwei, drei = b.phase2 or 0, b.phase3 or 0
	local tot = b.tot and math.clamp((b.jetzt - b.tot.seit) / 1.6, 0, 1) or 0
	local puls = 0.5 + 0.5 * math.sin(b.jetzt * (if b.offen > 0.5 then 7 else 2.4))
	for i, x in b.teile do
		local d = x.d
		local da = 1
		if d.ph == 2 then da = zwei elseif d.ph == 3 then da = drei elseif d.ph then da = if BB.phaseDa(d.ph, b.phase) then 1 else 0 end
		if d.arm and b.armAb[d.arm] then da *= math.clamp((3 - (b.jetzt - b.armAb[d.arm])) / 0.6, 0, 1) end -- abgeschossen: liegt noch kurz da
		if d.nur then da *= b.nur and b.nur[d.nur] or 0 end
		if b.weg then da *= 1 - b.weg end -- löst sich auf (Tod)
		local durch = 1 - (1 - (d.t or 0)) * da
		if durch ~= b.sicht[i] then
			b.sicht[i] = durch
			x.t.Transparency = durch
		end
		if d.glut then
			local c: Color3 = d.f
			if d.glut == "kern" or d.glut == "vorn" then
				local auf = if d.glut == "vorn" then b.offen else 0.35 + 0.65 * b.offen
				c = KERN_ZU:Lerp(KERN_AUF, math.clamp(auf * (0.75 + 0.25 * puls), 0, 1))
				if d.glut == "vorn" and b.offen < 0.05 then c = Color3.fromRGB(40, 60, 66) end
			elseif d.glut == "zahn" then
				c = d.f:Lerp(HEISS, 0.75 * zwei)
			elseif d.glut == "glut" then
				c = d.f:Lerp(GLUT2[b.id] or d.f, zwei)
			elseif b.zwinkern then
				c = d.f:Lerp(Color3.fromRGB(60, 40, 36), b.zwinkern)
			end
			if b.hell and b.hell > 0 then c = (c :: Color3):Lerp(Color3.new(1, 1, 1), 0.55 * b.hell) end
			if tot > 0 then c = (c :: Color3):Lerp(Color3.fromRGB(44, 46, 52), tot) end
			x.t.Color = c
		end
	end
end

-- ---------- Jedes Bild ----------
local function naechster(b: any): Vector3?
	local best, bd = nil, 70
	for _, sp in Players:GetPlayers() do
		local c = sp.Character
		local w = c and c.PrimaryPart
		if w then
			local d = (w.Position - b.fuss.Position).Magnitude
			if d < bd then best, bd = w.Position, d end
		end
	end
	return best
end

local function schritt(b: any, dt: number, jetzt: number)
	b.dt, b.jetzt, b.t = dt, jetzt, b.t + dt
	local figurDa = b.figur.Parent ~= nil and b.wurzel.Parent ~= nil
	if not figurDa and not b.tot then
		-- Match zu Ende oder Figur weg, ohne dass er fiel
		wegraeumen(b.nr)
		return
	end
	if b.stufe ~= Leistung.stufe and not b.tot then teileNeu(b) end
	local akt = b.akt
	if akt and jetzt > akt.von + akt.warn + akt.dauer + akt.luecke then
		b.akt = nil
		akt = nil
	end
	local art, u, s = b:lage()
	-- Wo er steht: normalerweise da, wo die Wurzel ist. Rast oder springt er, rechnet das Bild selbst (die Meldungen der Wurzel kommen dafür zu selten an)
	if figurDa and not b.tot then
		local w: CFrame = b.wurzel.CFrame * CFrame.new(0, -BB.FUSS, 0)
		local ziel = w.Position
		local eigen: Vector3? = nil
		if akt and akt.e.von and akt.e.nach then
			if akt.tat == "sprung" and akt.e.grab then
				-- gräbt sich ein und kommt am Ziel wieder heraus
				if art == "warn" then
					eigen = if s < 1.05 then akt.e.von else akt.e.nach
					local tief = if s < 1.05 then math.clamp((s - 0.15) / 0.85, 0, 1) else 1 - math.clamp((s - 1.25) / (akt.warn - 1.25), 0, 1)
					b.grab = tief
					if b.id ~= "titan" then eigen = (eigen :: Vector3) - Vector3.new(0, 13 * tief, 0) end -- der Titan versinkt in seiner eigenen Bewegung (Bossregung3)
				elseif art == "schlag" or (art == "luecke" and s < 0.35) then
					eigen, b.grab = akt.e.nach, nil
				end
			elseif akt.tat == "sprung" then
				local flug = math.min(0.8, akt.warn * 0.5)
				if art == "warn" then
					local k = math.clamp((s - (akt.warn - flug)) / flug, 0, 1)
					eigen = akt.e.von:Lerp(akt.e.nach, k) + Vector3.new(0, math.sin(k * math.pi) * (akt.e.hoch or 11), 0)
					b.flug = if k > 0 then k else nil
				elseif art == "schlag" or (art == "luecke" and s < 0.35) then
					eigen = akt.e.nach
				end
			elseif art == "schlag" and FAHRT[akt.tat] then
				eigen = akt.e.von:Lerp(akt.e.nach, u)
			elseif art == "luecke" and s < 0.35 and FAHRT[akt.tat] then
				eigen = akt.e.nach
			end
		end
		if art ~= "warn" or not akt or akt.tat ~= "sprung" then b.flug, b.grab = nil, nil end
		if eigen then
			b.versatz = eigen - ziel
			b.zeigPos = eigen
		else
			-- der Unterschied zur Wurzel klingt in einer Viertelsekunde ab, statt zu springen
			b.versatz = (b.versatz or Vector3.zero) * math.exp(-9 * dt)
			if b.versatz.Magnitude > 60 then b.versatz = Vector3.zero end
			b.zeigPos = ziel + b.versatz
		end
		local dreh = w.Rotation
		local alt = b.dreher or dreh
		b.dreher = (alt :: CFrame):Lerp(dreh, 1 - math.exp(-14 * dt))
		b.fuss = CFrame.new(b.zeigPos) * b.dreher
	end
	-- Tempo und Wenden aus dem, was man sieht
	local v = if dt > 0 then (b.zeigPos - b.altPos) / dt else Vector3.zero
	b.altPos = b.zeigPos
	if v.Magnitude > 120 then v = Vector3.zero end
	b.v = b.v:Lerp(v, 1 - math.exp(-12 * dt))
	local flach = Vector3.new(b.v.X, 0, b.v.Z)
	b.tempo = flach.Magnitude
	b.lokal = b.fuss:VectorToObjectSpace(b.v)
	local blick = b.fuss.LookVector
	local gier = math.atan2(-blick.X, -blick.Z)
	local dg = (gier - (b.gier or gier) + math.pi) % (2 * math.pi) - math.pi
	b.gier = gier
	b.wende += ((if dt > 0 then dg / dt else 0) - b.wende) * (1 - math.exp(-8 * dt))
	-- Der Kopf schaut den nächsten Spieler an
	if jetzt >= b.nahAb then
		b.nahAb = jetzt + 0.15
		b.nah = naechster(b)
	end
	local wohin = 0
	if b.nah then
		local l = b.fuss:PointToObjectSpace(b.nah)
		wohin = math.clamp(math.atan2(-l.X, -l.Z), -0.9, 0.9)
	end
	b.blickY = b:feder("blick", wohin, 1.6, 0.9)
	local h = figurDa and b.figur:GetAttribute("Hoch")
	b.hochZiel = if type(h) == "number" then h else b.plan.hoehe
	if figurDa and not b.tot then
		local ph = b.figur:GetAttribute("Phase") or 1
		if type(ph) == "number" and ph > b.phase then
			absprengen(b, b.phase, ph)
			b.phase = ph
			b.umbau = jetzt
		end
		if b.figur:GetAttribute("Armlos") ~= b.armlos then
			b.armlos = b.figur:GetAttribute("Armlos")
			for _, z in b.plan.zonen do
				local arm = BB.arm(z.name)
				if arm and not b.armAb[arm] and b.figur:GetAttribute("Arm_" .. arm) == 4 then
					b.armAb[arm] = jetzt
					b.armNeu = arm
				end
			end
		end
	end
	local neuePhase = if b.umbau then math.clamp((jetzt - b.umbau - 0.5) / 0.9, 0, 1) else 1
	b.phase2 = if b.phase == 2 then neuePhase elseif b.phase > 2 then 1 else 0
	b.phase3 = if b.phase >= 3 then neuePhase else 0
	local offen = figurDa and b.figur:GetAttribute("Offen") == true
	if offen and not b.warOffen then b:klang("offen") end
	b.warOffen = offen
	b.offen = b:feder("offen", if offen then 1 else 0, 2.2, 0.8)
	b.hell = math.max(0, (b.hell or 0) - dt * 4)
	b.nur = b.nur or {}
	b.nur.schirm = b:feder("schirm", if figurDa and b.figur:GetAttribute("Schirm") == true then 1 else 0, 3, 1)
	table.clear(b.J)
	table.clear(b.W)
	-- Auftritt: 0 … 1, danach nil
	b.kommt = if b.auftritt > 0 and jetzt - b.seit < b.auftritt then (jetzt - b.seit) / b.auftritt else nil
	local regung = B.REGUNG[b.id]
	if regung then regung(b, dt) end
	-- Gelenke ausrechnen
	local welt = b.welt
	for i, g in b.plan.gelenke do
		local f = b.frei[i]
		if f then
			if not f.boden then f.boden = b.fuss.Position.Y end
			flugSchritt(f, dt, f.hoch)
			welt[i] = f.cf
		elseif b.W[g.name] then
			welt[i] = b.W[g.name]
		else
			local cf = if g.eltern > 0 then welt[g.eltern] * g.ruhe else b.fuss * g.ruhe
			local j = b.J[g.name]
			welt[i] = if j then cf * j else cf
		end
	end
	local cfs = b.cfs
	for i, x in b.teile do cfs[i] = welt[x.d.j] * x.d.cf end
	workspace:BulkMoveTo(b.liste, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	if figurDa then
		local inv = (b.wurzel.CFrame :: CFrame):Inverse()
		for _, z in b.zonen do z.g.Transform = z.invers * inv * welt[z.j] * z.cf end
	end
	farben(b)
	truemmerBild(b, dt)
	if b.tot and jetzt - b.tot.seit > (b.totSek or 3) then wegraeumen(b.nr) end
end
B.schritt = schritt

-- ---------- Meldungen des Servers ----------
function B.effekt(art: string, e: any)
	if type(e) ~= "table" then return end
	if art == "bossda" then
		Bosston.laden()
		wartend[e.nr] = { seit = os.clock(), sek = tonumber(e.sek) or 2.6 }
		local da = bosse[e.nr]
		if da then da.auftritt, da.seit = wartend[e.nr].sek, os.clock() end
		suchAb = 0
		if typeof(e.pos) == "Vector3" then Bosston.klang("auftritt", e.pos) end
	elseif art == "bosstat" then
		local b = bosse[e.nr]
		if not b then
			suchAb = 0
			suchen(os.clock())
			b = bosse[e.nr]
		end
		if b and type(e.tat) == "string" then
			b.akt = { tat = e.tat, von = os.clock(), warn = tonumber(e.warn) or 0, dauer = tonumber(e.dauer) or 0, luecke = tonumber(e.luecke) or 0, e = e, schon = {} }
		end
	elseif art == "bossflaeche" then
		Flaeche.neu(e)
	elseif art == "bossflaecheweg" then
		Flaeche.weg(e.nr)
		FX.geschosseWeg(e.nr)
		local b = bosse[e.nr]
		if b then b.akt = nil end
	elseif art == "bossgeschoss" then
		FX.geschoss(e)
	elseif art == "bosstod" then
		local b = bosse[e.nr]
		Flaeche.weg(e.nr)
		FX.geschosseWeg(e.nr)
		if b and not b.tot then
			local weg = if typeof(e.von) == "Vector3" then b.fuss.Position - e.von else b.fuss.LookVector * -1
			weg = Vector3.new(weg.X, 0, weg.Z)
			b.tot = { seit = os.clock(), weg = if weg.Magnitude > 0.1 then weg.Unit else Vector3.zAxis, schon = {} }
			b.akt = nil
			b.kommt, b.auftritt = nil, 0
			b:klang("tod")
			for _, s in b.toene do s:Destroy() end
			b.toene = {}
		end
	elseif art == "treffer" and typeof(e.pos) == "Vector3" then
		-- eigener Treffer: Er zuckt in Schussrichtung, ein Treffer in den Kern blitzt dort hell auf
		for _, b in bosse do
			if not b.tot and (e.pos - (b.fuss.Position + Vector3.new(0, b.hoch, 0))).Magnitude < b.plan.weite + 2 then
				b:stoss("zuck", if e.kopf then 5 else 1.6)
				if e.kopf then
					b.hell = 1
					FX.funken(e.pos, (e.pos - b.fuss.Position).Unit, 6, Color3.fromRGB(110, 255, 236))
					b:klang("pling")
				end
			end
		end
	end
end

-- Läuft als Schleife mit, solange der Boss lebt (Motor, Schwirren, Brummen)
function B.schleife(b: any, name: string, laut: number, tempo: number)
	local s = b.toene[name]
	if not s or not s.Parent then
		if b.jetzt < (b.tonAb or 0) then return end
		b.tonAb = b.jetzt + 1
		local n, t, l = Ton.anTeil(name, b.wurzel, 0.5, 120, true)
		if not n then return end
		b.toene[name] = n
		b.toene[name .. "T"] = nil
		s = n
		b.grund = b.grund or {}
		b.grund[name] = { t = t, l = l }
	end
	local g = b.grund[name]
	s.PlaybackSpeed = g.t * tempo
	s.Volume = math.clamp(g.l * 2 * laut, 0, 2)
end
Boss.schleife = B.schleife

function B.bild(dt: number)
	local jetzt = os.clock()
	dt = math.min(dt, 0.1)
	suchen(jetzt)
	for _, b in bosse do
		local ok, f = pcall(schritt, b, dt, jetzt)
		if not ok then
			warn("[Blechduell] Boss-Bild:", f)
			wegraeumen(b.nr)
			suchAb = jetzt + 5
		end
	end
	Flaeche.bild(jetzt)
	FX.bild(dt, jetzt)
end

function B.start()
	Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
		if type(art) == "string" and (string.sub(art, 1, 4) == "boss" or art == "treffer") then B.effekt(art, e) end
	end)
	RunService:BindToRenderStep("BlechduellBossbild", Enum.RenderPriority.Camera.Value - 1, B.bild)
end

return B
