--!strict
-- Die Halle antwortet: Geräte zischen und leuchten beim Öffnen, in der Werkstatt wird in Stößen geschweißt, Automaten wachen auf, Statuen glühen,
-- Drohnen ziehen eine Lichtspur, ab und zu schlägt irgendwo Metall. Alles nur auf dem eigenen Rechner, mit den Obergrenzen aus Effektkasten.luau.
-- Festgemacht ist alles an Teilen, nie an festen Orten – die Halle darf wachsen und umgebaut werden:
--   Attribut „Klang“ an einem Teil (server/Halle.luau): automat, dampf, luefter, maschine, statue, theke, truhe
--   Namen und Merkmale, die es ohnehin gibt: Hinweis-Knopf der Geräte, „Statue“ mit Skin, Truhenteile (Attribut „Stufe“), „Lampenkopf“, „Fass“, „Kiste“,
--   „Topf“, „Wand“ (Lampen auch ohne Namen: kleines Leuchtteil mit eigenem Licht), Flieger und Hologramm im Ordner „Leben“, Schweißfunken (fallende Teilchen „Treiben“)
-- Kosten: zehnmal je Sekunde ein Abstand je Stelle; auf „Niedrig“ zweimal je Sekunde und nur Töne.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local PPS = game:GetService("ProximityPromptService")
local Netz = require(game:GetService("ReplicatedStorage").Shared.Netz)
local Leistung = require(script.Parent.Leistung)
local K = require(script.Parent.Effektkasten)

local H = {}
local rgb = Color3.fromRGB
local WARM, EIS, GOLD = rgb(255, 176, 84), rgb(110, 214, 255), rgb(255, 204, 92)

export type Stelle = { art: string, teil: BasePart, ab: number, nah: boolean, nr: number, schleife: Sound?, an: number, aus: number }
H.stellen = {} :: { Stelle }
H.stoesse = {} :: { BasePart } -- Fässer, Kisten, Pflanzen: klingen, wenn man dagegen läuft
H.lampen = {} :: { BasePart }
H.waende = {} :: { BasePart }
H.still = nil :: (() -> boolean)? -- Rückruf: Menü offen? Dann keine seltenen Geräusche und nichts im Vorbeigehen
-- So nah muss man sein, und so lange antwortet dieselbe Stelle danach nicht mehr
H.NAH = { automat = { 9, 16 }, theke = { 13, 25 }, statue = { 9, 22 }, truhe = { 11, 18 }, holo = { 13, 20 }, maschine = { 10, 15 } } :: { [string]: { number } }
-- Schleifen: Name, Lautstärke, Hörweite, Tonhöhe
H.SCHLEIFE = {
	holo = { "fx_summen", 0.2, 34, 1 }, drohne = { "fx_surren", 0.1, 26, 1 }, automat = { "fx_surren", 0.05, 16, 0.5 }, maschine = { "fx_summen", 0.16, 28, 0.7 },
	luefter = { "fx_surren", 0.13, 48, 0.36 },
} :: { [string]: { any } }

local lobby: Instance? = nil
local kinder, lebend = -1, -1
local mitte = Vector3.zero
local hoehe = 0 -- Oberkante des Bodens

-- ---------- Stellen finden ----------
local bekannt: { [Instance]: Stelle } = {}
local function stelle(art: string, teil: BasePart)
	local alt = bekannt[teil]
	if alt then
		table.insert(H.stellen, alt)
		return
	end
	if art == "truhe" then -- eine Truhe hat viele Teile: eins genügt
		for _, s in H.stellen do
			if s.art == "truhe" and (s.teil.Position - teil.Position).Magnitude < 5 then return end
		end
	end
	local jetzt = os.clock()
	local s: Stelle = { art = art, teil = teil, ab = jetzt + 1.5, nah = false, nr = #H.stellen + 1, schleife = nil, an = 0, aus = jetzt + 2 }
	bekannt[teil] = s
	table.insert(H.stellen, s)
end
local function hauptteil(o: Instance): BasePart?
	if o:IsA("BasePart") then return o end
	if o:IsA("Model") then
		local p = o.PrimaryPart or o:FindFirstChild("Leib") or o:FindFirstChildWhichIsA("BasePart")
		return if p and p:IsA("BasePart") then p else nil
	end
	return nil
end
local LISTE: { [string]: { BasePart } } = { Fass = H.stoesse, Kiste = H.stoesse, Topf = H.stoesse, Lampenkopf = H.lampen, Wand = H.waende }
local function spur(licht: BasePart)
	if Leistung.stufe < 3 or licht:FindFirstChild("FxSpur") then return end
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = Vector3.new(-0.3, 0, 0), Vector3.new(0.3, 0, 0)
	a.Parent, b.Parent = licht, licht
	local t = Instance.new("Trail")
	t.Name = "FxSpur"
	t.Attachment0, t.Attachment1 = a, b
	t.Color = ColorSequence.new(licht.Color)
	t.Lifetime = 0.9
	t.LightEmission = 1
	t.LightInfluence = 0
	t.FaceCamera = true
	t.Transparency = NumberSequence.new(0.45, 1)
	t.WidthScale = NumberSequence.new(1, 0)
	t.Parent = licht
end
function H.suchen()
	local l = workspace:FindFirstChild("Lobby")
	local leben = l and l:FindFirstChild("Leben")
	local n, m = if l then #l:GetChildren() else 0, if leben then #leben:GetChildren() else 0
	if l == lobby and n == kinder and m == lebend then return end
	if l ~= lobby then table.clear(bekannt) end
	lobby, kinder, lebend = l, n, m
	for _, liste in { H.stellen :: any, H.stoesse :: any, H.lampen :: any, H.waende :: any } do table.clear(liste) end
	if not l then return end
	local boden = l:FindFirstChild("Boden")
	if boden and boden:IsA("BasePart") then
		mitte = boden.Position
		hoehe = mitte.Y + math.min(boden.Size.X, boden.Size.Y, boden.Size.Z) / 2 -- die Scheibe liegt: Ihre dünnste Seite ist die Dicke
	end
	for _, t in l:GetChildren() do
		local art = t:GetAttribute("Klang")
		local p = hauptteil(t)
		if not p then continue end
		local liste = LISTE[t.Name]
		if type(art) == "string" then
			stelle(art, p)
		elseif liste then
			table.insert(liste, p)
		elseif t.Name == "Statue" then
			if t:GetAttribute("Skin") then stelle("statue", p) end
		elseif t:GetAttribute("Stufe") then
			stelle("truhe", p)
		else
			local e = t:FindFirstChild("Treiben")
			if e and e:IsA("ParticleEmitter") and e.Acceleration.Y < -20 then
				stelle("schweissen", p)
			elseif p.Material == Enum.Material.Neon and p:FindFirstChildOfClass("PointLight") and math.max(p.Size.X, p.Size.Y, p.Size.Z) < 8 and not string.find(t.Name, "Portal") and not string.find(t.Name, "Geraet") then
				table.insert(H.lampen, p)
			end
		end
	end
	for _, t in if leben then leben:GetChildren() else {} do
		local art, p = t:GetAttribute("Leben"), hauptteil(t)
		if not p then continue end
		if art == "drohne" then
			stelle("drohne", p)
			local licht = t:FindFirstChild("Licht")
			if licht and licht:IsA("BasePart") then spur(licht) end
		elseif art == "holo" then
			stelle("holo", p)
		end
	end
end

-- ---------- Was eine Stelle tut, wenn man herankommt ----------
local function boden(p: Vector3): Vector3 return Vector3.new(p.X, hoehe + 0.15, p.Z) end
local function zuMir(p: BasePart): Vector3
	local cam = workspace.CurrentCamera
	local d = if cam then cam.CFrame.Position - p.Position else Vector3.zAxis
	d = Vector3.new(d.X, 0, d.Z)
	return if d.Magnitude > 0.1 then d.Unit else Vector3.zAxis
end
-- Ein Leuchtteil schwillt kurz an und geht genau auf seine alte Farbe zurück
local farbeVon: { [BasePart]: Color3 } = {}
local function anschwellen(t: BasePart, farbe: Color3, wieviel: number, sek: number)
	if Leistung.stufe <= 1 or farbeVon[t] then return end
	local alt = t.Color
	farbeVon[t] = alt
	TweenService:Create(t, TweenInfo.new(sek * 0.25), { Color = alt:Lerp(farbe, wieviel) }):Play()
	task.delay(sek * 0.3, function()
		TweenService:Create(t, TweenInfo.new(sek * 0.65), { Color = alt }):Play()
		task.delay(sek * 0.7, function()
			farbeVon[t] = nil
			if t.Parent then t.Color = alt end
		end)
	end)
end

local TUT: { [string]: (s: Stelle, p: Vector3) -> () } = {}
H.TUT = TUT
local SPIEL = { rgb(255, 90, 220), rgb(61, 252, 255), rgb(255, 200, 74) }
local MELODIE = { { 1, 1.26, 1.5 }, { 1.5, 1.12, 1.68 }, { 0.84, 1.26, 1.68 } }
function TUT.automat(s: Stelle, p: Vector3)
	local f = (s.teil:GetAttribute("KlangFarbe") :: any) or SPIEL[s.nr % #SPIEL + 1]
	local lied = MELODIE[s.nr % #MELODIE + 1]
	for i, h in lied do
		task.delay((i - 1) * 0.17, function() K.ton("fx_geraetNah", h * K.streu(0.02), 0.3, p, 30) end)
	end
	anschwellen(s.teil, f, 0.55, 1.6)
	K.licht(p + zuMir(s.teil) * 2.2, f, 13, 1.7, 1.6)
	K.glut(p + zuMir(s.teil) * 1.6 - Vector3.new(0, 2.2, 0), 12, f, 3)
	K.ring(boden(p) + Vector3.new(0, 0.06, 0), f, 14, 0.7)
end
-- Theke für Ersatzteile: Der Schraubstock surrt zu, das Werkstück knackt, ein paar Funken fallen
function TUT.theke(s: Stelle, p: Vector3)
	K.ton("fx_servo", 1.2 * K.streu(0.08), 0.24, p, 36)
	task.delay(0.55, function()
		K.ton("fx_blech", 1.1 * K.streu(0.08), 0.22, p, 32)
		K.funken(p + Vector3.new(0, 0.8, 0), Vector3.new(0, 1, 0), 9, WARM)
	end)
	K.licht(p + zuMir(s.teil) * 2, WARM, 15, 1.2, 1.8)
end
function TUT.statue(s: Stelle, p: Vector3)
	local m = s.teil.Parent
	local rumpf = m and m:FindFirstChild("Rumpf")
	local f = if rumpf and rumpf:IsA("BasePart") then rumpf.Color:Lerp(Color3.new(1, 1, 1), 0.25) else EIS
	K.ton("fx_sog", 0.8 * K.streu(0.05), 0.24, p, 32)
	K.licht(p + zuMir(s.teil) * 4 + Vector3.new(0, 1, 0), f, 18, 1.5, 2.6)
	K.glut(p - Vector3.new(0, 3.4, 0), 24, f, 6)
	K.saeule(p - Vector3.new(0, 3.6, 0), f, 9, 13, 2)
end
function TUT.truhe(s: Stelle, p: Vector3)
	K.ton("kisteWackeln", K.streu(0.1), 0.2, p, 30)
	K.licht(p + zuMir(s.teil) * 3, s.teil.Color, 14, 1.6, 1.8)
	K.glut(p, 18, s.teil.Color:Lerp(GOLD, 0.5), 3.5)
	K.saeule(p - Vector3.new(0, 0.8, 0), s.teil.Color:Lerp(GOLD, 0.5), 5, 4.5, 1.4)
end
function TUT.holo(s: Stelle, p: Vector3)
	K.ton("fx_rausch", 1.35 * K.streu(0.05), 0.24, boden(p) + Vector3.new(0, 4, 0), 36)
	K.ring(boden(p) + Vector3.new(0, 1.9, 0), EIS, 22, 0.9)
	K.glut(boden(p) + Vector3.new(0, 1.9, 0), 24, EIS, 9)
	K.saeule(boden(p) + Vector3.new(0, 1.9, 0), EIS, 12, 20, 1.8)
end
function TUT.maschine(s: Stelle, p: Vector3)
	K.ton("fx_servo", K.streu(0.1), 0.24, p, 34)
	K.dampf(p, zuMir(s.teil), 9)
	K.licht(p + zuMir(s.teil) * 2, WARM, 13, 1.3, 1.5)
end

-- ---------- Schweißen: ein Stoß von gut einer Sekunde, dann Pause, dazwischen fährt der Arm ----------
local function schweissen(s: Stelle, jetzt: number, ohr: Vector3)
	local p = s.teil.Position
	local e = s.teil:FindFirstChild("Treiben")
	local quelle = if e and e:IsA("ParticleEmitter") then e else nil
	if s.an > 0 then
		if Leistung.stufe == 2 and jetzt < s.an and K.darf("schweiss" .. s.nr, 0.25) then K.funken(p, Vector3.new(0, 1, 0), 5, WARM) end
		if jetzt >= s.an then
			s.an = 0
			s.aus = jetzt + 4 + math.random() * 7 -- am Koloss wird gleich hinter dem Startplatz geschweißt: selten genug, dass es nicht zum Dauerton wird
			if quelle and Leistung.stufe >= 3 then quelle.Enabled = false end
			K.glut(p, 5, WARM, 0.8) -- die Naht glüht nach
			if (p - ohr).Magnitude < 50 and math.random() < 0.4 then K.ton("fx_servo", K.streu(0.12), 0.14, p, 40) end
		end
		return
	end
	if quelle and quelle.Enabled and Leistung.stufe >= 3 then quelle.Enabled = false end
	if jetzt < s.aus then return end
	local dauer = 1 + math.random() * 0.9
	s.an = jetzt + dauer
	if (p - ohr).Magnitude > 75 then return end
	if quelle and Leistung.stufe >= 3 then quelle.Enabled = true end
	K.ton("fx_knistern", 1.1 * K.streu(0.08), 0.3, p, 46)
	K.licht(p + zuMir(s.teil) * 1.5, rgb(190, 220, 255), 20, 2.4, dauer)
	K.funken(p, Vector3.new(0, 1, 0), 8, WARM)
end

-- ---------- Seltene Einzelgeräusche: eins alle 9 bis 21 Sekunden, nie zweimal dasselbe ----------
local function wand(ohr: Vector3): Vector3
	local w = H.waende[math.random(math.max(1, #H.waende))]
	return if w then w.Position + (mitte - w.Position).Unit * 2.5 else ohr + Vector3.new(30, 10, 0)
end
local flackert: { [BasePart]: boolean } = {}
-- Eine Lampe in der Nähe setzt kurz aus: dunkel, halb, wieder an – langsam genug, dass nichts blitzt
function H.lampeFlackert(l: BasePart)
	if flackert[l] or not l.Parent then return end
	flackert[l] = true
	local farbe = l.Color
	local licht = l:FindFirstChildOfClass("PointLight")
	local hell = if licht then licht.Brightness else 0
	local function stand(t: number)
		if not l.Parent then return end
		l.Color = if t >= 1 then farbe else farbe:Lerp(Color3.new(0, 0, 0), 1 - t)
		if licht then licht.Brightness = hell * t end
	end
	stand(0.25)
	K.funken(l.Position - Vector3.new(0, 0.8, 0), nil, 6, WARM)
	task.delay(0.55, function() stand(0.6) end)
	task.delay(0.7, function() stand(0.3) end)
	task.delay(1.3, function()
		stand(1)
		flackert[l] = nil
	end)
end
local SELTEN: { [string]: (ohr: Vector3) -> () } = {
	schlag = function(ohr) K.ton("fx_metallFern", K.streu(0.14), 0.24, wand(ohr), 230) end,
	grollen = function(ohr) K.ton("fx_grollen", K.streu(0.12), 0.22, wand(ohr), 250) end,
	servo = function(ohr) K.ton("fx_servo", 0.8 * K.streu(0.14), 0.2, wand(ohr) + Vector3.new(0, 8, 0), 210) end,
	dampf = function(ohr)
		-- aus der Wand, die am nächsten ist: Man soll den Stoß auch sehen
		local best: BasePart?, weg = nil, math.huge
		for _, w in H.waende do
			local d = (w.Position - ohr).Magnitude
			if d < weg and d > 8 then best, weg = w, d end
		end
		if not best then return end
		local rein = (mitte - best.Position) * Vector3.new(1, 0, 1)
		local p = boden(best.Position) + rein.Unit * 2.6 + Vector3.new(0, 1.2, 0)
		K.ton("fx_dampf", 0.85 * K.streu(0.1), 0.34, p, 210) -- die Halle ist groß: Auch quer hindurch noch leise zu hören
		for i = 0, 2 do task.delay(i * 0.16, function() K.dampf(p, rein.Unit + Vector3.new(0, 0.4, 0), 5) end) end
	end,
	lampe = function(ohr)
		local best: BasePart?, weg = nil, 60
		for _, l in H.lampen do
			local d = (l.Position - ohr).Magnitude
			if d < weg then best, weg = l, d end
		end
		if not best then return end
		K.ton("fx_funke", K.streu(0.12), 0.3, best.Position, 75)
		if Leistung.stufe >= 2 then H.lampeFlackert(best) end
	end,
}
H.SELTEN = SELTEN
local NAMEN = { "schlag", "grollen", "servo", "dampf", "lampe" }
local seltenAb, zuletzt = 0, ""
H.SELTEN_AB = { 9, 21 }

-- ---------- Gegen Fass, Kiste, Pflanze gelaufen ----------
local tempo = 0
local function stossen(p: Vector3, v: number)
	if v < 9 or not K.darf("stossen0", 0.1) then return end
	for i, t in H.stoesse do
		local d = t.Position - p
		local g = t.Size
		local halb = if t:IsA("Part") and t.Shape == Enum.PartType.Cylinder then math.min(g.Y, g.Z) / 2 else math.max(g.X, g.Z) / 2 -- stehende Walzen liegen auf der Seite: X ist die Höhe
		if math.abs(d.Y) < 4.2 and d.X * d.X + d.Z * d.Z < (halb + 2) ^ 2 then
			if not K.darf("stoss" .. i, 3) or not K.darf("stossen", 0.35) then return end
			local weg = Vector3.new(-d.X, 0, -d.Z)
			local rand = t.Position + (if weg.Magnitude > 0.1 then weg.Unit * halb else Vector3.zero)
			rand = Vector3.new(rand.X, p.Y - 0.5, rand.Z)
			if t.Name == "Topf" then
				K.ton("fx_blatt", K.streu(0.12), 0.3, rand, 26)
				K.splitter(rand + Vector3.new(0, 2.6, 0), Vector3.new(0, 1, 0), 6, rgb(86, 160, 84))
			else
				local blech = t.Name == "Fass" or t.Material == Enum.Material.Metal
				K.ton(if blech then "fx_blech" else "fx_aufHolz", (if blech then 1 else 0.55) * K.streu(0.1), 0.26, rand, 34)
				K.dampf(rand - Vector3.new(0, 1.4, 0), Vector3.new(0, 1, 0), 3, rgb(190, 180, 164))
				if blech then K.funken(rand, weg, 6) end
			end
			return
		end
	end
end

-- ---------- Geräte: herantreten und öffnen ----------
local function umfeld(bild: BasePart): BasePart? -- der Leuchtrahmen gehört zu dem Bildschirm, auf dem er liegt
	local l = bild.Parent
	local best: BasePart?, weg = nil, 2.5
	for _, t in if l then l:GetChildren() else {} do
		if t.Name == "GeraetRahmen" and t:IsA("BasePart") then
			local d = (t.Position - bild.Position).Magnitude
			if d < weg then best, weg = t, d end
		end
	end
	return best
end
function H.geraetNah(prompt: ProximityPrompt)
	local bild = prompt.Parent
	if not bild or not bild:IsA("BasePart") or type(prompt:GetAttribute("Reiter")) ~= "string" then return end
	if not K.darf("nah" .. tostring(prompt:GetAttribute("Reiter")), 4) then return end
	local r = umfeld(bild)
	local f = if r then r.Color else EIS
	K.ton("fx_geraetNah", 0.9 * K.streu(0.03), 0.22, bild.Position, 30)
	task.delay(0.09, function() K.ton("fx_relais", 0.9 * K.streu(0.05), 0.2, bild.Position, 30) end)
	if r then anschwellen(r, Color3.new(1, 1, 1), 0.6, 0.9) end
	K.licht(bild.Position + zuMir(bild) * 2.4, f, 14, 1.3, 1.1)
end
-- zweiter Ton je Gerät: { Name, Tonhöhe, Lautstärke }
H.GERAET = { arsenal = { "fx_blech", 0.8, 0.3 }, skins = { "fx_kleid", 1, 0.35 }, kisten = { "kisteWackeln", 0.9, 0.4 }, aufgaben = { "fx_geraetNah", 1.3, 0.3 }, pass = { "fx_sog", 1.25, 0.28 },
	fortschritt = { "fx_servo", 1.3, 0.25 } } :: { [string]: { any } }
local durchGeraet = -9
function H.geraetAuf(prompt: ProximityPrompt)
	local bild, reiter = prompt.Parent, prompt:GetAttribute("Reiter")
	if not bild or not bild:IsA("BasePart") or type(reiter) ~= "string" or not K.darf("geraet", 0.4) then return end
	durchGeraet = os.clock()
	local r = umfeld(bild)
	local f = if r then r.Color else EIS
	local p = bild.Position
	local z = H.GERAET[reiter] or H.GERAET.aufgaben
	K.ton("fx_dampf", K.streu(0.06), 0.36, p, 50)
	task.delay(0.07, function() K.ton(z[1], z[2] * K.streu(0.03), z[3], p, 50) end)
	local vorn = zuMir(bild)
	local quer = vorn:Cross(Vector3.yAxis)
	for _, s in { -1, 1 } do K.dampf(p + quer * s * 3.6 - Vector3.new(0, 3.4, 0), quer * s + Vector3.new(0, 0.7, 0) + vorn * 0.5, 9, f:Lerp(Color3.new(1, 1, 1), 0.75)) end
	K.ring(boden(p) + Vector3.new(0, 0.95, 0), f, 20, 0.6)
	K.glut(boden(p) + Vector3.new(0, 1, 0), 24, f, 10)
	for _, s in { -1, 1 } do K.saeule(boden(p) + quer * s * 4.4 + Vector3.new(0, 0.9, 0), f, 3.4, 11, 0.9) end
	K.licht(p + vorn * 3, f, 20, 2.2, 0.9)
	if r then anschwellen(r, Color3.new(1, 1, 1), 0.8, 0.7) end
end
-- Menü auf oder zu (kam es vom Gerät, hat das schon geklungen)
function H.menue(an: boolean)
	if an and os.clock() - durchGeraet < 0.5 then return end
	if K.darf("menue", 0.12) then K.ton(if an then "fx_menuAuf" else "fx_menuZu", K.streu(0.02), 0.3) end
end

-- ---------- Skin, Hut, Aura, Level, Aufgabe: Es geschieht am Roboter selbst ----------
local function fuss(w: BasePart): Vector3 return w.Position - Vector3.new(0, 2.15, 0) end
function H.angezogen(figur: Model, eigen: boolean)
	local w, rumpf = figur.PrimaryPart, figur:FindFirstChild("Rumpf")
	if not w then return end
	local f = if rumpf and rumpf:IsA("BasePart") then rumpf.Color else EIS
	local p = w.Position
	K.ton("fx_kleid", K.streu(0.05), if eigen then 0.4 else 0.2, p, 45)
	task.delay(0.16, function() K.ton("fx_aufMetall", 0.6, if eigen then 0.3 else 0.14, p, 45) end)
	for i = 0, 3 do
		local a = i * math.pi / 2 + 0.6
		local r = Vector3.new(math.cos(a), 0, math.sin(a))
		K.dampf(fuss(w) + r * 1.4, r + Vector3.new(0, 0.5, 0), 3, f:Lerp(Color3.new(1, 1, 1), 0.6))
	end
	K.funken(p + Vector3.new(0, 1, 0), Vector3.new(0, 1, 0), 14, f:Lerp(GOLD, 0.35))
	K.saeule(fuss(w), f, 6, 9, 0.9)
	K.licht(p + Vector3.new(0, 3, 0), f:Lerp(Color3.new(1, 1, 1), 0.3), 15, 2, 0.8)
end
function H.auraAn(figur: Model, eigen: boolean)
	local w = figur.PrimaryPart
	if not w then return end
	K.ton("fx_sog", 1.1 * K.streu(0.04), if eigen then 0.36 else 0.18, w.Position, 45)
	K.ring(fuss(w), EIS, 13, 0.7)
	K.glut(fuss(w), 24, EIS, 4.5)
	K.saeule(fuss(w), EIS, 5, 9, 1)
end
-- Aufstieg: eine Säule aus Glut steigt um den eigenen Roboter hoch, der Boden bebt leise
function H.aufstieg(stark: boolean)
	local c = Players.LocalPlayer.Character
	local w = c and c.PrimaryPart
	if not w or not K.darf("aufstieg", 1.5) then return end
	local f = if stark then GOLD else rgb(120, 255, 170)
	if stark then K.ton("fx_tief", 1.3, 0.3) end
	for i = 0, if stark then 2 else 0 do
		task.delay(i * 0.28, function()
			if not w.Parent then return end
			K.ring(fuss(w), f, 11 + 4 * i, 0.7)
			K.glut(fuss(w), if stark then 22 else 14, f, 5)
		end)
	end
	K.saeule(fuss(w), f, if stark then 9 else 5, if stark then 17 else 9, if stark then 1.7 else 1)
	K.licht(w.Position + Vector3.new(0, 3, 0), f, 20, 2.2, 1.4)
end
local profil: any = nil
local function erledigt(p: any): number
	local n = 0
	for _, a in if type(p.aufgaben) == "table" then p.aufgaben else {} do
		if type(a) == "table" and a.fertig then n += 1 end
	end
	return n
end
function H.profil(p: any)
	if type(p) ~= "table" then return end
	local vor = profil
	profil = p
	if not vor then return end
	if (tonumber(p.gesamt) or 0) > (tonumber(vor.gesamt) or 0) then
		H.aufstieg(true)
	elseif erledigt(p) > erledigt(vor) then -- (ein neuer Tag macht die Zahl kleiner, nie größer)
		H.aufstieg(false)
		K.ton("aufgabe", 1.1, 0.35)
	end
end
type Kleid = { figur: Model, skin: any, hut: any, aura: any, ort: Vector3, ab: number }
local kleider: { [Player]: Kleid } = {}
local function kleiderSehen(ohr: Vector3, jetzt: number)
	for sp in kleider do
		if not sp.Parent then kleider[sp] = nil end
	end
	for _, sp in Players:GetPlayers() do
		local c = sp.Character
		local w = c and c.PrimaryPart
		if not c or not w then continue end
		local skin, hut, aura = c:GetAttribute("Skin"), c:GetAttribute("HutNr"), c:GetAttribute("Aura")
		local k = kleider[sp]
		if not k then
			kleider[sp] = { figur = c, skin = skin, hut = hut, aura = aura, ort = w.Position, ab = jetzt }
			continue
		end
		if (w.Position - mitte).Magnitude < 160 and (w.Position - ohr).Magnitude < 45 and (w.Position - k.ort).Magnitude < 12 and jetzt - k.ab > 0.3 then
			local eigen = sp == Players.LocalPlayer
			if c ~= k.figur and (skin ~= k.skin or hut ~= k.hut) then
				k.ab = jetzt
				H.angezogen(c, eigen)
			elseif aura ~= k.aura and aura ~= nil then
				k.ab = jetzt
				H.auraAn(c, eigen)
			end
		end
		k.figur, k.skin, k.hut, k.aura, k.ort = c, skin, hut, aura, w.Position
	end
end

-- ---------- Takt ----------
local taktAb, suchAb, schleifenAb = 0, 0, 0
local letzterOrt: Vector3?, letzteZeit = nil, 0
-- Was hoch oben hängt (ein Reaktor in der Hallenmitte), muss am Boden noch zu hören sein: So viel weiter reicht es
local function hoch(p: Vector3): number return math.max(0, p.Y - hoehe - 8) end
local function schleifen(ohr: Vector3)
	-- nur die nächsten drei laufen
	local nah: { { s: Stelle, d: number } } = {}
	for _, s in H.stellen do
		local e = H.SCHLEIFE[s.art]
		if e then
			local d = (s.teil.Position - ohr).Magnitude
			if d < e[3] + hoch(s.teil.Position) then table.insert(nah, { s = s, d = d }) elseif s.schleife then
				s.schleife:Destroy()
				s.schleife = nil
			end
		end
	end
	table.sort(nah, function(a: any, b: any) return a.d < b.d end)
	for i = #nah, K.SCHLEIFEN + 1, -1 do
		local s = nah[i].s
		if s.schleife then
			s.schleife:Destroy()
			s.schleife = nil
		end
	end
	for i = 1, math.min(#nah, K.SCHLEIFEN) do
		local s = nah[i].s
		local e = H.SCHLEIFE[s.art]
		if not s.schleife or not s.schleife.Parent then s.schleife = K.schleife(e[1], s.teil, e[2], e[3] + hoch(s.teil.Position), e[4] * (0.95 + (s.nr % 5) * 0.025)) end
	end
end
function H.takt()
	local jetzt = os.clock()
	if jetzt < taktAb then return end
	local niedrig = Leistung.stufe <= 1
	taktAb = jetzt + (if niedrig then 0.5 else 0.1)
	if jetzt >= suchAb then
		suchAb = jetzt + 1.5
		H.suchen()
	end
	local cam = workspace.CurrentCamera
	if not lobby or not cam then return end
	local ohr = cam.CFrame.Position
	if (ohr - mitte).Magnitude > 200 then -- man ist auf einer Karte (die Halle steht dann nur für Untätige)
		for _, s in H.stellen do
			if s.schleife then
				s.schleife:Destroy()
				s.schleife = nil
			end
		end
		return
	end
	if jetzt >= schleifenAb then
		schleifenAb = jetzt + 0.5
		schleifen(ohr)
	end
	for _, s in H.stellen do
		if s.art == "schweissen" and s.teil.Parent then schweissen(s, jetzt, ohr) end
	end
	local still = H.still
	local ruhe = still ~= nil and still()
	if seltenAb == 0 then seltenAb = jetzt + 6 end
	if jetzt >= seltenAb then
		seltenAb = jetzt + H.SELTEN_AB[1] + math.random() * (H.SELTEN_AB[2] - H.SELTEN_AB[1])
		local n = NAMEN[math.random(#NAMEN)]
		if n == zuletzt then n = NAMEN[table.find(NAMEN, n) :: number % #NAMEN + 1] end
		zuletzt = n
		if not ruhe then SELTEN[n](ohr) end
	end
	kleiderSehen(ohr, jetzt)
	local c = Players.LocalPlayer.Character
	local w = c and c.PrimaryPart
	if not w then
		letzterOrt = nil
		return
	end
	local p = w.Position
	local vor = letzterOrt
	if vor then
		local v = (Vector3.new(p.X - vor.X, 0, p.Z - vor.Z).Magnitude) / math.max(jetzt - letzteZeit, 0.01)
		stossen(p, math.max(tempo, if v < 60 then v else 0)) -- mit dem Tempo von eben: Am Fass selbst steht man schon fast
		tempo = if v < 60 then v else 0
	end
	letzterOrt, letzteZeit = p, jetzt
	if ruhe then return end
	for _, s in H.stellen do
		local e = H.NAH[s.art]
		if not e or not s.teil.Parent then continue end
		local d = s.teil.Position - p
		local weg = math.sqrt(d.X * d.X + d.Z * d.Z)
		if weg < e[1] then
			if not s.nah and jetzt >= s.ab then
				s.nah = true
				-- zwei Automaten nebeneinander antworten nacheinander, nicht im Chor
				if K.darf("vorbei", 0.8) then
					s.ab = jetzt + e[2]
					TUT[s.art](s, s.teil.Position)
				else
					s.nah = false
				end
			end
		elseif weg > e[1] + 2.5 then
			s.nah = false
		end
	end
end

function H.start()
	PPS.PromptShown:Connect(H.geraetNah)
	PPS.PromptTriggered:Connect(H.geraetAuf)
	Netz.holen("Profil").OnClientEvent:Connect(H.profil)
	local offen = false
	RunService.Heartbeat:Connect(function()
		local still = H.still
		local jetzt = still ~= nil and still()
		if jetzt ~= offen then
			offen = jetzt
			H.menue(offen)
		end
		H.takt()
	end)
end

return H
