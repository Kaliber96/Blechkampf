--!strict
-- Zombies kommen herein, nur Bild und Ton: Erst wackelt es am Einstieg (Gitter klappert, Bretter knacken, Steine rieseln), dann bricht er auf, und die Figur klettert hindurch.
-- Die losen Teile stehen schon auf der Karte (ZmRaeume.einstieg, Merkmale „Ein“ und „Stueck“); hier werden sie nur bewegt, es entstehen keine neuen. Später, wenn gerade
-- keiner hinsieht, sind Bretter, Gitter und Deckel wieder an ihrem Platz. Den Weg der Figur rechnet shared/ZmHerein.luau, Arme und Beine dazu Regung.luau.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local H = require(RS.Shared.ZmHerein)
local ZK = require(RS.Shared.ZmKarte)
local Netz = require(RS.Shared.Netz)
local Effekte = require(script.Parent.Effekte)
local Ton = require(script.Parent.Ton)
local Leistung = require(script.Parent.Leistung)

local Z = {}
Z.ZURUECK = 9 -- frühestens so viele Sekunden nach dem Letzten ist alles wieder heil …
Z.SPAET = 40 -- … und spätestens dann, auch wenn jemand hinsieht
Z.HOERT = 75 -- so weit hört man es

local V, CF, Winkel = Vector3.new, CFrame.new, CFrame.Angles
local sin = math.sin

-- ---------- Die losen Teile ----------
type Stueck = { t: BasePart, cf: CFrame, nr: number, v: Vector3, w: Vector3, boden: number }
type Loch = { e: any, rahmen: CFrame, teile: { Stueck }, warnAb: number, warnBis: number, aufAb: number, zuletzt: number, rest: number, staub: number }
local loecher: { [number]: Loch } = {} -- nur die, an denen gerade etwas geschieht
local nachNr: { [number]: { BasePart } } = {}
local karte: Instance? = nil
local sucheAb = 0
Z.loecher = loecher -- (für die Prüfungen)

local function sammeln(k: Instance)
	karte = k
	table.clear(nachNr)
	table.clear(loecher)
	for _, t in k:GetDescendants() do
		if t.Name ~= "Einstieg" or not t:IsA("BasePart") then continue end
		local nr = t:GetAttribute("Ein")
		if type(nr) == "number" then
			local l = nachNr[nr] or {}
			nachNr[nr] = l
			table.insert(l, t)
		end
	end
end
-- Lage des Lochs: auf der Wandfläche (beim Gully in seiner Mitte), -Z in den Raum
local function rahmen(e: any): CFrame
	return CF(e.pos) * Winkel(0, math.rad(e.blick), 0) * CF(0, 0, if e.art == "gully" then 0 else H.WAND)
end
local function loch(nr: number): Loch?
	local e = ZK.EINSTIEGE[nr]
	local k = workspace:FindFirstChild("Karte")
	if not e or not k then return nil end
	-- neue Karte, oder ihre Teile waren beim letzten Mal noch nicht alle da
	if k ~= karte or not nachNr[nr] and os.clock() > sucheAb then
		sucheAb = os.clock() + 3
		sammeln(k)
	end
	local l = loecher[nr]
	if l then return l end
	local teile: { Stueck } = {}
	for _, t in nachNr[nr] or {} do
		table.insert(teile, { t = t, cf = t.CFrame, nr = t:GetAttribute("Stueck") :: number, v = Vector3.zero, w = Vector3.zero, boden = e.pos.Y + math.min(t.Size.X, t.Size.Y, t.Size.Z) / 2 + 0.03 })
	end
	l = { e = e, rahmen = rahmen(e), teile = teile, warnAb = 0, warnBis = 0, aufAb = 0, zuletzt = os.clock(), rest = 0, staub = 0 }
	loecher[nr] = l
	return l
end
local function weit(p: Vector3): number
	local cam = workspace.CurrentCamera
	return if cam then (cam.CFrame.Position - p).Magnitude else 0
end
-- Mitte der Öffnung
local function mitte(l: Loch): Vector3 return (l.rahmen * CF(0, if l.e.art == "gully" then 0.4 elseif l.e.art == "fenster" then 4 else 1.6, -0.3)).Position end

local STAUB: { [string]: Enum.Material } = { fenster = Enum.Material.Wood, schacht = Enum.Material.Metal, gully = Enum.Material.Metal, haufen = Enum.Material.Concrete }
-- { Name, Tonhöhe, Lautstärke } beim Wackeln und beim Aufbrechen
local TOENE: { [string]: { { any } } } = {
	fenster = { { "einschlag", 0.6, 0.7 }, { "rk_truemmer", 1.5, 0.35 } },
	schacht = { { "rk_klack", 1.7, 0.3 }, { "rk_klack", 1.1, 0.55 } },
	gully = { { "rk_klack", 1.3, 0.3 }, { "rk_klack", 0.75, 0.55 } },
	haufen = { { "einschlag", 0.45, 0.6 }, { "rk_truemmer", 1, 0.35 } },
}

-- Gleich kommt hier einer
function Z.warnen(nr: number, sek: number)
	local l = loch(nr)
	if not l then return end
	local t = os.clock()
	l.zuletzt = t
	local p = mitte(l)
	if weit(p) > 140 then return end
	if t >= l.warnBis then l.warnAb = t end
	l.warnBis = math.max(l.warnBis, t + sek)
	local ton = TOENE[l.e.art][1]
	Ton.ton(ton[1], ton[2], ton[3], p, Z.HOERT)
	if Ton.zm then Ton.zm.klopfen(nr, l.e.art, p, l.aufAb > 0) end -- er hämmert, poltert, scharrt (Zmklang.luau)
end
-- Er bricht durch. Liegt schon alles am Boden (der Nächste durch dasselbe Loch), staubt es nur
function Z.brechen(nr: number)
	local l = loch(nr)
	if not l then return end
	local t = os.clock()
	l.zuletzt, l.warnBis = t, 0
	local p = mitte(l)
	local d = weit(p)
	if d < 110 then
		local art = l.e.art
		Effekte.landung(p, if l.aufAb > 0 then 0.3 else 0.9, STAUB[art])
		if l.aufAb == 0 then
			if art == "fenster" then Effekte.splitter(p, Color3.fromRGB(176, 140, 96), 5) end
			local ton = TOENE[art][2]
			Ton.ton(ton[1], ton[2], ton[3], p, Z.HOERT)
		end
	end
	if Ton.zm then Ton.zm.bruch(nr, l.e.art, p, l.aufAb > 0) end
	if l.aufAb > 0 then return end
	l.aufAb, l.rest = t, 0
	for i, s in l.teile do
		-- jedes Stück fliegt ein wenig anders, aber bei jedem gleich (aus seiner Nummer, kein Zufall)
		local q = sin(i * 12.9 + nr * 7.3)
		local seite = (l.rahmen:PointToObjectSpace(s.cf.Position)).X
		if l.e.art == "fenster" then
			s.v = l.rahmen:VectorToWorldSpace(V(seite * 1.2 + q * 2.5, 2.5 + 2 * math.abs(q), -6.5 - 2.5 * q))
			s.w = V(4 + 3 * q, 2 * q, 5 * q)
		elseif l.e.art == "haufen" then
			s.v = l.rahmen:VectorToWorldSpace(V(seite * 1.9 + (if seite >= 0 then 1.5 else -1.5), 2 + 1.6 * math.abs(q), -3.4 - 1.6 * q))
			s.w = V(5 * q, 3, 4 * q)
		end
	end
end

local function fliegt(s: Stueck, t: number): CFrame
	-- Wurf mit Schwerkraft bis auf den Boden, dort bleibt es flach liegen
	local p0 = s.cf.Position
	local a = -30
	local fall = (-s.v.Y - math.sqrt(s.v.Y * s.v.Y - 2 * a * math.max(0, p0.Y - s.boden))) / a
	local k = math.min(t, fall)
	local p = p0 + V(s.v.X * k, s.v.Y * k + a / 2 * k * k, s.v.Z * k)
	local dreh = s.cf.Rotation * Winkel(s.w.X * k, s.w.Y * k, s.w.Z * k)
	if t > fall then
		-- auslaufen: kippt auf die flache Seite
		local r = H.weich((t - fall) / 0.2)
		local g = s.t.Size
		local blick = s.cf.LookVector
		local gier = math.atan2(-blick.X, -blick.Z)
		local liegt = Winkel(0, gier + s.w.Y, 0) * (if g.Z <= g.Y then Winkel(math.pi / 2, 0, 0) else CF())
		dreh = dreh:Lerp(liegt, r)
	end
	return CF(p) * dreh
end
-- Lage eines Stücks t Sekunden nach dem Aufbrechen
local function offen(l: Loch, s: Stueck, t: number): CFrame
	local art = l.e.art
	if art == "schacht" then
		-- Das Gitter kippt an der Unterkante nach vorn und knallt auf den Boden, hüpft noch einmal
		local w = math.min(1, t / 0.38)
		w = w * w
		if t > 0.38 then w = 1 - 0.07 * math.max(0, sin((t - 0.38) * 14)) * math.max(0, 1 - (t - 0.38) / 0.45) end
		local angel = l.rahmen * CF(0, 0.16, -0.14)
		return angel * Winkel(-w * (math.pi / 2 - 0.02), 0, 0) * angel:ToObjectSpace(s.cf)
	elseif art == "gully" then
		-- Der Deckel hüpft hoch und rutscht neben das Loch
		local w = H.weich(t / 0.4)
		local hin = V(2.2, -0.16, 0.8) * w + V(0, 1.5 * sin(math.min(1, t / 0.4) * math.pi), 0)
		return CF(s.cf.Position + hin) * Winkel(0, 0, -0.5 * sin(math.min(1, t / 0.4) * math.pi)) * s.cf.Rotation
	end
	return fliegt(s, t)
end
Z.DAUERT = 1.6 -- danach liegt alles still

-- Sieht die Kamera hin?
local function imBild(p: Vector3): boolean
	local cam = workspace.CurrentCamera
	if not cam then return false end
	local v = p - cam.CFrame.Position
	return v.Magnitude < 130 and cam.CFrame.LookVector:Dot(v) > 0.35 * v.Magnitude
end
local function lochBild(nr: number, l: Loch, t: number)
	if l.aufAb > 0 then
		local seit = t - l.aufAb
		if seit < Z.DAUERT + 0.1 then
			for _, s in l.teile do s.t.CFrame = offen(l, s, math.min(seit, Z.DAUERT)) end
		elseif t - l.zuletzt > Z.ZURUECK and (t - l.zuletzt > Z.SPAET or not imBild(mitte(l))) then
			for _, s in l.teile do s.t.CFrame = s.cf end
			loecher[nr] = nil
		end
	elseif t < l.warnBis then
		-- wackeln: immer stärker, jedes Stück für sich; Gitter und Deckel als Ganzes
		local k = math.clamp((t - l.warnAb) / 0.35, 0.3, 1)
		for _, s in l.teile do
			local q = if l.e.art == "fenster" or l.e.art == "haufen" then s.nr * 2.1 else 0
			local x = sin(t * 43 + q) * k
			s.t.CFrame = CF(0.05 * x, 0.06 * math.max(0, sin(t * 31 + q)) * k, 0.05 * sin(t * 37 + q * 2) * k) * s.cf * Winkel(0, 0, 0.03 * x)
		end
		if t >= l.staub then
			l.staub = t + 0.22
			Effekte.landung(mitte(l), 0.25, STAUB[l.e.art])
		end
	elseif l.warnBis > 0 and t - l.warnBis > 1 then
		-- es kam doch keiner (das Match war gerade aus)
		for _, s in l.teile do s.t.CFrame = s.cf end
		loecher[nr] = nil
	end
end

-- ---------- Die Figur ----------
-- r: Eintrag der Figur in Regung.luau. r.ein = { ab, dauer, art, ort, … }, solange sie klettert
local function zonenSetzen(r: any, ganz: CFrame)
	for _, z in r.ein.zonen do z.w.C0 = ganz * z.c0 end
end
local function fertig(r: any)
	zonenSetzen(r, CF())
	for _, x in r.ein.teile do if x.t.LocalTransparencyModifier == 1 and not Leistung.verborgen(x.t) then x.t.LocalTransparencyModifier = 0 end end
	r.ein, r.einGanz, r.einKriecht = nil, nil, 0
end
-- Kommt die Figur gerade (wieder) herein? frisch: Sie ist eben erst aufgetaucht
function Z.pruefen(r: any, t: number, frisch: boolean)
	local zahl = r.figur:GetAttribute("EinZahl")
	if zahl == r.einZahl then return end
	local war = r.einZahl
	r.einZahl = zahl
	local art, ort, nr = r.figur:GetAttribute("EinArt"), r.figur:GetAttribute("EinOrt"), r.figur:GetAttribute("EinNr")
	if type(zahl) ~= "number" or type(art) ~= "string" or typeof(ort) ~= "CFrame" or not H.DAUER[art] then return end
	r.steigt = -9 -- er gräbt sich nicht aus dem Boden
	if not frisch and war == nil then return end -- stand schon da, als man dazukam
	if r.ein then fertig(r) end
	local zonen, teile = {}, {}
	for _, k in r.figur:GetChildren() do
		if not k:IsA("BasePart") or k == r.wurzel then continue end
		local w = k:FindFirstChildOfClass("Weld")
		if w and w.Part0 == r.wurzel then table.insert(zonen, { w = w, c0 = w.C0 }) end
		if k.Transparency < 1 and not Leistung.verborgen(k) then table.insert(teile, { t = k }) end
	end
	r.ein = { ab = t, dauer = H.DAUER[art], art = art, ort = ort, zonen = zonen, teile = teile, u = 0 }
	if type(nr) == "number" and nr > 0 then
		r.ein.rahmen = rahmen(ZK.EINSTIEGE[nr])
		Z.brechen(nr)
	elseif weit(ort.Position) < 110 then
		Effekte.landung(ort.Position - V(0, H.STEHT * r.s, 0), 0.8, Enum.Material.Concrete)
	end
end
-- Jedes Bild: Wo ist der Körper jetzt? r.einGanz = Bewegung des ganzen Körpers gegenüber der Wurzel, r.einKriecht = so sehr liegt er auf dem Bauch
function Z.figur(r: any, t: number)
	local x = r.ein
	if not x then return end
	local u = (t - x.ab) / x.dauer
	if u >= 1 then
		fertig(r)
		return
	end
	x.u = u
	local lage, kriecht = H.lage(x.art, u, r.s)
	local wurzel: CFrame = r.wurzel.CFrame
	-- gegen Ende geht es weich in die Lage über, die die Figur wirklich hat (der Server hat sie vielleicht schon ein Stück geschoben)
	local ganz = wurzel:Inverse() * x.ort:Lerp(wurzel, H.weich((u - 0.5) * 2)) * lage
	r.einGanz, r.einKriecht = ganz, kriecht
	zonenSetzen(r, ganz)
	-- Was noch tief im Loch steckt, sieht man nicht: So schaut auch hinter der Wand und in der Decke darunter nichts heraus
	local f = x.rahmen
	if not f then return end
	for _, p in x.teile do
		local weg = u < 0.1 -- (im ersten Augenblick stehen die Teile noch, wo sie gebaut wurden)
		if not weg then
			local o = f:PointToObjectSpace(p.t.Position)
			weg = if x.art == "gully" then o.Y < -0.5 else o.Z > H.TIEF
		end
		local m = p.t.LocalTransparencyModifier
		if weg and m ~= 1 then p.t.LocalTransparencyModifier = 1 elseif not weg and m == 1 then p.t.LocalTransparencyModifier = 0 end
	end
end

function Z.bild()
	local t = os.clock()
	for nr, l in loecher do lochBild(nr, l, t) end
end
function Z.start()
	Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
		if art == "zmEin" and type(e) == "table" and type(e.nr) == "number" then Z.warnen(e.nr, math.clamp(tonumber(e.sek) or 0, 0, 6)) end
	end)
	RunService.Heartbeat:Connect(Z.bild)
end

return Z
