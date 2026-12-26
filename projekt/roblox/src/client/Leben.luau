--!strict
-- Leben auf den Karten: Zuschauer hüpfen und jubeln, Fahnen wehen, Lüfter drehen sich, Vögel und Drohnen kreisen.
-- Der Server stellt die Modelle nur hin (Attribut „Leben“, siehe server/Detail.luau); bewegt werden sie allein auf dem eigenen Rechner.
-- Kosten: Alle Teile eines Bildes gehen in einem Rutsch (BulkMoveTo), und nur, was nah genug ist und vor der Kamera liegt.
-- Auf „Mittel“ jedes zweite Bild, auf „Niedrig“ steht alles still.
local RunService = game:GetService("RunService")
local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Sprache"))
local Leistung = require(script.Parent.Leistung)
local Text = require(script.Parent.Text)

local G = {}
local PI = math.pi
G.WEIT = { fan = 130, fahne = 170, dreh = 90, flamme = 130, vogel = 1e9, drohne = 1e9, ring = 140, holo = 140, rad = 170, pendel = 170, kolben = 110 } :: { [string]: number } -- weiter weg steht es still
G.HOECHSTENS = 240 -- so viele Teile bewegt ein Bild höchstens (nahe Dinge zuerst dran, reihum)

type Ding = { tempo: number, art: string, basis: CFrame, teile: { BasePart }, lage: { CFrame }, ph: number, bahn: { number }?, modell: Model }
G.dinge = {} :: { Ding }
G.bewegt = 0 -- Teile im letzten Bild (für die Prüfung)
local jubelBis = 0
local jubelStark = 0

-- Die Menge jubelt: nach einem Abschuss kurz, am Ende eines Matches lange
function G.jubel(sekunden: number, stark: number?)
	jubelBis = math.max(jubelBis, os.clock() + sekunden)
	jubelStark = stark or 1
end

-- Vögel: Der Server schickt nur drei Klötze (Leib und zwei Flügel). Hier werden daraus richtige Vögel – runder Leib, Kopf, Schnabel, Schwanz und spitze
-- Flügelenden. Alles Neue hängt am Leib oder am Flügel und fliegt von selbst mit; bewegt werden weiter nur die drei. Auch für die Vögel in der Ferne (Fernleben.luau).
function G.gefieder(leib: BasePart, fluegel: { { teil: BasePart, seite: number } })
	if Leistung.stufe <= 1 or leib:FindFirstChild("Feder") then return end
	local g = leib.Size.Z / 1.5
	local f, mat = leib.Color, leib.Material
	local _, _, hell = f:ToHSV()
	local spitze = f:Lerp(Color3.new(0, 0, 0), if hell > 0.75 then 0.7 else 0.35) -- helle Vögel haben dunkle Flügelspitzen wie Möwen
	local function feder(klasse: string, x: number, y: number, z: number, cf: CFrame, farbe: Color3, an: BasePart, rund: boolean?)
		local p = Instance.new(klasse :: any) :: BasePart
		p.Name = "Feder"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, false, true
		p.Size, p.Color, p.Material = Vector3.new(x, y, z) * g, farbe, mat
		p.CFrame = an.CFrame * cf
		if rund then
			local k = Instance.new("SpecialMesh")
			k.MeshType = Enum.MeshType.Sphere
			k.Parent = p
		end
		local w = Instance.new("Weld")
		w.Part0, w.Part1, w.C0 = an, p, cf
		w.Parent = p
		p.Parent = leib
	end
	local rumpf = Instance.new("SpecialMesh")
	rumpf.MeshType = Enum.MeshType.Sphere
	rumpf.Scale = Vector3.new(1.05, 1.15, 1.1)
	rumpf.Parent = leib
	feder("Part", 0.38, 0.38, 0.44, CFrame.new(0, 0.13 * g, -0.76 * g), f, leib, true)
	feder("WedgePart", 0.12, 0.1, 0.34, CFrame.new(0, 0.1 * g, -1.08 * g), Color3.fromRGB(240, 160, 50), leib) -- läuft nach vorn spitz zu
	for _, s in { -1, 1 } do -- Schwanz: zwei schmale Dreiecke, die nach hinten auseinandergehen
		feder("WedgePart", 0.05, 0.3, 0.72, CFrame.new(s * 0.13 * g, 0.05 * g, 0.98 * g) * CFrame.Angles(0, s * 0.16, 0) * CFrame.fromMatrix(Vector3.zero, Vector3.new(0, s, 0), Vector3.new(-s, 0, 0), Vector3.new(0, 0, 1)), spitze, leib)
	end
	for _, k in fluegel do
		local t, s = k.teil, k.seite
		t.Size = Vector3.new(0.85 * g, 0.07 * g, 0.72 * g)
		feder("WedgePart", 0.055, 0.72, 1.2, CFrame.new(s * 0.42 * g, 0, 0) * CFrame.Angles(0, 0, -s * 0.24) * CFrame.fromMatrix(Vector3.new(s * 0.6 * g, 0, 0), Vector3.new(0, s, 0), Vector3.new(0, 0, -1), Vector3.new(-s, 0, 0)), spitze, t)
	end
end

local ferngrenze = 55 -- weiter weg bewegen sich Zuschauer, Fahnen und Flammen nur jedes zweite Bild, ab der doppelten Weite jedes dritte: Das sieht dort niemand
local function aufnehmen(m: Model)
	local art = m:GetAttribute("Leben")
	if type(art) ~= "string" then return end
	local teile: { BasePart } = {}
	for _, t in m:GetChildren() do
		if t:IsA("BasePart") then table.insert(teile, t) end
	end
	if art == "holo" then teile = { m.PrimaryPart :: BasePart } end -- der Rest ist angeschweißt und kommt mit
	local erstes = teile[1]
	if not erstes then return end
	-- Drehpunkt: bei Zuschauern die Füße, sonst das erste Teil
	local basis: CFrame = erstes.CFrame
	if art == "fan" then basis = basis * CFrame.new(0, -erstes.Size.Y * 0.68, 0) end
	local lage: { CFrame } = {}
	for i, t in teile do lage[i] = basis:Inverse() * t.CFrame end
	local bahn: { number }? = nil
	if art == "vogel" or art == "drohne" then
		bahn = {}
		for i, n in { "BahnX", "BahnZ", "BahnR", "BahnS", "BahnY", "BahnT", "BahnW" } do (bahn :: { number })[i] = tonumber(m:GetAttribute(n)) or 1 end
	end
	if art == "vogel" then
		local fluegel = {}
		for _, t in teile do
			if t.Name == "FluegelL" or t.Name == "FluegelR" then table.insert(fluegel, { teil = t, seite = if t.Name == "FluegelL" then -1 else 1 }) end
		end
		G.gefieder(erstes, fluegel)
	end
	local p = basis.Position
	table.insert(G.dinge, { tempo = tonumber(m:GetAttribute("Tempo")) or 1, art = art, basis = basis, teile = teile, lage = lage, ph = (p.X * 0.37 + p.Z * 0.61) % (2 * PI), bahn = bahn, modell = m })
end

-- Wo ein Flieger gerade ist und wohin er schaut
function G.flug(b: { number }, t: number): CFrame
	local w = b[7] + t * b[6]
	local x, z = b[1] + math.cos(w) * b[3], b[2] + math.sin(w) * b[3] * b[4]
	local vx, vz = -math.sin(w) * b[6], math.cos(w) * b[4] * b[6]
	local y = b[5] + math.sin(w * 3 + b[7]) * 1.6
	local ort = Vector3.new(x, y, z)
	-- in der Kurve legt er sich nach innen
	return CFrame.lookAt(ort, ort + Vector3.new(vx, 0, vz)) * CFrame.Angles(0, 0, if b[6] > 0 then -0.28 else 0.28)
end

local BEWEGEN: { [string]: (d: Ding, t: number, cf: { CFrame }) -> () } = {}

function BEWEGEN.fan(d: Ding, t: number, cf: { CFrame })
	local freude = if os.clock() < jubelBis then jubelStark else 0
	local p = d.basis.Position
	-- Die Welle: läuft alle 14 Sekunden einmal um die Mauer
	local welle = math.max(0, math.cos(math.atan2(p.Z, p.X) - t * 2 * PI / 14)) ^ 14
	local takt = t * (5.2 + d.ph * 0.25) + d.ph * 3
	local hoch = math.abs(math.sin(takt)) * (0.14 + freude * 0.75) + welle * 0.9
	local arme = math.min(1, 0.25 + 0.2 * math.sin(takt * 0.7) + freude + welle)
	local k = d.basis * CFrame.new(0, hoch, 0) * CFrame.Angles(0, math.sin(takt * 0.31) * 0.25, math.sin(takt * 0.5) * 0.07)
	for i, teil in d.teile do
		local l = d.lage[i]
		if teil.Name == "ArmL" or teil.Name == "ArmR" then
			-- um die Schulter nach oben schwingen
			local s = if teil.Name == "ArmL" then 1 else -1
			local schulter = CFrame.new(l.Position.X * 0.75, l.Position.Y - teil.Size.Y * 0.35, 0)
			cf[#cf + 1] = k * schulter * CFrame.Angles(0, 0, s * (1.9 - arme * 1.75)) * CFrame.new(0, teil.Size.Y * 0.45, 0)
		else
			cf[#cf + 1] = k * l
		end
	end
end

function BEWEGEN.fahne(d: Ding, t: number, cf: { CFrame })
	-- Jede Bahn hängt an der vorigen: Der Wind läuft vom Mast zur Spitze und wird dabei stärker
	local c = d.basis * CFrame.new(-0.43, 0, 0)
	for i = 1, #d.teile do
		local w = math.sin(t * 3.6 - i * 1.05 + d.ph) * (0.1 + i * 0.07)
		c = c * CFrame.Angles(0, w, -0.02 * i)
		cf[#cf + 1] = c * CFrame.new(0.43, 0, 0)
		c = c * CFrame.new(0.84, 0, 0)
	end
end

function BEWEGEN.dreh(d: Ding, t: number, cf: { CFrame })
	local k = CFrame.new(d.basis.Position) * CFrame.Angles(0, t * 5 + d.ph, 0) * CFrame.new(-d.basis.Position)
	for i = 1, #d.teile do cf[#cf + 1] = k * (d.basis * d.lage[i]) end
end

-- Lobby: Lichtringe drehen sich waagrecht, das Hologramm schwebt und dreht sich
function BEWEGEN.ring(d: Ding, t: number, cf: { CFrame })
	local k = d.basis * CFrame.new(0, math.sin(t * 0.9 + d.ph) * 0.35, 0) * CFrame.Angles(0, t * d.tempo, 0)
	for i = 1, #d.teile do cf[#cf + 1] = k * d.lage[i] end
end
function BEWEGEN.holo(d: Ding, t: number, cf: { CFrame })
	cf[#cf + 1] = d.basis * CFrame.new(0, math.sin(t * 1.3) * 0.3, 0) * CFrame.Angles(0, t * d.tempo, 0)
end

-- Große Halle: Lüfterräder drehen sich um die Achse ihres ersten Teils, der Arm am Kran pendelt um seinen Haken, Kolben pumpen
function BEWEGEN.rad(d: Ding, t: number, cf: { CFrame })
	local k = d.basis * CFrame.Angles(t * d.tempo + d.ph, 0, 0) -- die Nabe ist eine liegende Walze: X ist ihre Achse
	for i = 1, #d.teile do cf[#cf + 1] = k * d.lage[i] end
end
function BEWEGEN.pendel(d: Ding, t: number, cf: { CFrame })
	local k = d.basis * CFrame.Angles(math.sin(t * d.tempo) * 0.035, math.sin(t * d.tempo * 0.37) * 0.12, math.cos(t * d.tempo * 0.8) * 0.025)
	for i = 1, #d.teile do cf[#cf + 1] = k * d.lage[i] end
end
function BEWEGEN.kolben(d: Ding, t: number, cf: { CFrame })
	local h = math.sin(t * d.tempo * 2 + d.ph)
	local k = CFrame.new(0, h * math.abs(h) * 0.7, 0)
	for i = 1, #d.teile do cf[#cf + 1] = k * (d.basis * d.lage[i]) end
end

function BEWEGEN.flamme(d: Ding, t: number, cf: { CFrame })
	for i = 1, #d.teile do
		local n = t * (7 + i) + d.ph + i * 2
		cf[#cf + 1] = d.basis * d.lage[i] * CFrame.new(0, math.sin(n) * 0.16, 0) * CFrame.Angles(math.sin(n * 0.7) * 0.13, t * 1.4 * (if i % 2 == 0 then -1 else 1), math.cos(n * 0.9) * 0.13)
	end
end

function BEWEGEN.vogel(d: Ding, t: number, cf: { CFrame })
	local k = G.flug(d.bahn :: { number }, t)
	-- schlagen und zwischendurch gleiten
	local kraft = math.clamp(math.sin(t * 0.7 + d.ph) * 1.6 + 0.5, 0.06, 1)
	local w = math.sin(t * 9 + d.ph) * 0.75 * kraft + 0.12
	for i, teil in d.teile do
		local s = if teil.Name == "FluegelL" then -1 elseif teil.Name == "FluegelR" then 1 else 0
		cf[#cf + 1] = if s == 0 then k else k * CFrame.new(s * teil.Size.X * 0.12, teil.Size.Y, 0) * CFrame.Angles(0, 0, s * w) * CFrame.new(s * teil.Size.X * 0.5, 0, 0)
	end
end

function BEWEGEN.drohne(d: Ding, t: number, cf: { CFrame })
	local k = G.flug(d.bahn :: { number }, t * 0.8) * CFrame.new(0, math.sin(t * 2.3 + d.ph) * 0.3, 0)
	for i, teil in d.teile do
		cf[#cf + 1] = if teil.Name == "Leib" then k elseif teil.Name == "Licht" then k * CFrame.new(0, -0.3, 0)
			else k * CFrame.new(0, 0.28, 0) * CFrame.Angles(0, t * (if teil.Name == "FluegelL" then 13 else -13), 0)
	end
end

-- ---------- Die großen Tafeln über der Mauer: Spielstand, Uhr und Meldungen ----------
type Tafel = { kopf: TextLabel, uhr: TextLabel, gross: TextLabel, links: TextLabel, rechts: TextLabel, zeilen: { TextLabel }, meldung: TextLabel }
local tafeln: { [Instance]: Tafel } = {} -- bewusst keine schwachen Schlüssel: Roblox räumte sonst Einträge weg, deren Tafel noch in der Welt steht
local letzterStand: any = nil
local meldungBis = 0
G.tafeln = tafeln

local function schild(sg: Instance, x: number, y: number, b: number, h: number, farbe: Color3, wo: Enum.TextXAlignment): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Position, t.Size = UDim2.fromScale(x, y), UDim2.fromScale(b, h)
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = farbe
	t.TextXAlignment = wo
	t.Text = ""
	t.Parent = sg
	return t
end
local function tafelBauen(l: BasePart)
	local sg = Instance.new("SurfaceGui")
	sg.AutoLocalize = false
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 36
	sg.LightInfluence = 0
	sg.Brightness = 1.6
	local WEISS, GRAU = Color3.fromRGB(240, 244, 252), Color3.fromRGB(150, 162, 190)
	local L, M, R = Enum.TextXAlignment.Left, Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
	local t: Tafel = { kopf = schild(sg, 0.04, 0.05, 0.6, 0.13, GRAU, L), uhr = schild(sg, 0.66, 0.04, 0.3, 0.16, WEISS, R), gross = schild(sg, 0.06, 0.26, 0.88, 0.5, WEISS, M),
		links = schild(sg, 0.05, 0.24, 0.4, 0.62, Color3.fromRGB(255, 100, 88), M), rechts = schild(sg, 0.55, 0.24, 0.4, 0.62, Color3.fromRGB(92, 152, 255), M),
		zeilen = {}, meldung = schild(sg, 0.05, 0.3, 0.9, 0.42, Color3.fromRGB(255, 58, 64), M) }
	for i = 1, 3 do table.insert(t.zeilen, schild(sg, 0.06, 0.06 + i * 0.22, 0.88, 0.19, WEISS, L)) end
	sg.Parent = l
	tafeln[l] = t
end

-- Zahl hinter dem Namen: je Spielart zählt etwas anderes
local PUNKTE = { zm = true, bz = true, kl = true, rk = true }
function G.tafelTexte(s: any): { kopf: string, uhr: string, gross: string, links: string, rechts: string, zeilen: { string } }
	local r = { kopf = "", uhr = "", gross = "", links = "", rechts = "", zeilen = {} :: { string } }
	if type(s) ~= "table" or s.phase == "pause" then
		r.gross = "BLECHDUELL"
		return r
	end
	local modus = S.t(tostring(s.modusName or ""))
	r.kopf = if S.sprache == "de" or S.sprache == "en" then string.upper(modus) else modus -- string.upper kennt nur A bis Z: „Ñ“ oder „ж“ blieben klein
	local rest = tonumber(s.rest) or 0
	r.uhr = if s.ohneUhr then S.t("Welle " .. tostring(s.runde)) elseif s.phase == "spiel" then string.format("%d:%02d", rest // 60, rest % 60) else ""
	local l = if type(s.tafel) == "table" then s.tafel else {}
	if l[1] and l[1].team ~= nil and type(s.teams) == "table" then
		r.links, r.rechts = tostring(s.teams[1] or 0), tostring(s.teams[2] or 0)
	else
		for i = 1, math.min(3, #l) do
			local wert = if s.modus == "gg" then l[i].stufe elseif PUNKTE[s.modus] then l[i].punkte else l[i].k
			r.zeilen[i] = i .. "  " .. tostring(l[i].name) .. "  –  " .. tostring(math.floor(tonumber(wert) or 0))
		end
	end
	return r
end
function G.tafelNeu(s: any)
	letzterStand = s
	local r = nil
	local frei = os.clock() >= meldungBis
	local function setze(l: TextLabel, was: string)
		if l.Text ~= was then l.Text = was end
	end
	for l, t in tafeln do
		if l.Parent then
			r = r or G.tafelTexte(s)
			setze(t.kopf, r.kopf)
			setze(t.uhr, r.uhr)
			setze(t.gross, if frei then r.gross else "")
			setze(t.links, if frei then r.links else "")
			setze(t.rechts, if frei then r.rechts else "")
			for i, z in t.zeilen do setze(z, if frei then r.zeilen[i] or "" else "") end
			if frei then setze(t.meldung, "") end
		end
	end
end
-- Kurze Meldung groß auf den Tafeln (z. B. ein Kopfschuss)
function G.tafelMeldung(text: string, sekunden: number)
	meldungBis = os.clock() + sekunden
	for l, t in tafeln do
		if l.Parent then t.meldung.Text = text end
	end
	G.tafelNeu(letzterStand)
end

-- Flackernde Birnen in den verbarrikadierten Zimmern (server/Raum.luau): Meistens leuchtet sie ruhig, ab und zu sackt sie kurz weg
local birnen: { [PointLight]: { birne: BasePart, hell: number, farbe: Color3, stand: number, nr: number } } = {}
G.birnen = birnen -- (für die Prüfung)
function G.flackern(t: number)
	for l, b in birnen do
		local n = if Leistung.stufe <= 1 then 0 else math.noise(t * 2.6, b.nr * 7.3, 0.5)
		local s = if n > 0.3 then 0.2 elseif n > 0.16 then 0.6 else 1
		if b.stand ~= s then
			b.stand = s
			l.Brightness = b.hell * s
			b.birne.Color = b.farbe:Lerp(Color3.new(), (1 - s) * 0.6)
		end
	end
end

-- Lichtbahnen der Lobby (server/Halle.luau): Ein heller Schein läuft über die Schwellen auf das Portal zu
local schwellen: { [BasePart]: { nr: number, farbe: Color3, stand: number } } = {}
G.schwellen = schwellen -- (für die Prüfung)
function G.bahnen(t: number)
	local kopf = (t * 0.8 % 1) * 9 - 1
	for p, s in schwellen do
		local weg = kopf - s.nr
		local n = if Leistung.stufe <= 1 then 0.5 elseif weg < 0 then math.max(0, 1 + weg * 2) else math.max(0, 1 - weg / 2.6) -- vorn hart, hinten ein Schweif
		n = math.floor(n * 8 + 0.5) / 8
		if s.stand ~= n then
			s.stand = n
			p.Color = s.farbe:Lerp(Color3.new(), 0.72 * (1 - n))
		end
	end
end

local ordner: { [string]: Instance? } = {}
local anzahl: { [string]: number } = {}
local bahnlobby: Instance? = nil
local bahnzahl = 0
-- Neue Karte oder Lobby? Dann ihre lebenden Dinge einsammeln (die Zierde einer Karte kommt nach und nach an)
local versucht: { [Instance]: boolean } = {} -- in diesem Durchgang schon angesehen
-- happen: höchstens so viele neue auf einmal (ohne Angabe alle)
function G.suchen(happen: number?)
	local lobby = workspace:FindFirstChild("Lobby")
	local da = if lobby then #lobby:GetChildren() else 0
	if lobby ~= bahnlobby or da ~= bahnzahl then
		bahnlobby, bahnzahl = lobby, da
		table.clear(schwellen)
		for _, p in if lobby then lobby:GetChildren() else {} do
			local f = p.Name == "Lichtschwelle" and p:GetAttribute("Farbe")
			if f and p:IsA("BasePart") then schwellen[p] = { nr = tonumber(p:GetAttribute("Nr")) or 0, farbe = f :: Color3, stand = -1 } end
		end
	end
	local neu = false
	for _, name in { "Karte", "Lobby" } do
		local o = workspace:FindFirstChild(name)
		local z = o and o:FindFirstChild(if name == "Karte" then "Zierde" else "Leben")
		local n = if z then #z:GetChildren() else 0
		if ordner[name] ~= z or anzahl[name] ~= n then
			ordner[name], anzahl[name] = z, n
			neu = true
		end
	end
	if not neu and not G.offen then return end
	G.offen = false
	if neu then table.clear(versucht) end
	local neue = 0
	table.clear(G.dinge)
	-- Was zu einer abgebauten Karte oder Lobby gehörte, sofort vergessen (die Liste hielte es sonst für immer im Speicher)
	for _, liste in { G.alt, tafeln :: any, birnen :: any } do
		for i in liste do
			if not i:IsDescendantOf(workspace) then liste[i] = nil end
		end
	end
	for _, z in ordner do
		for _, k in (z :: Instance):GetChildren() do
			if k.Name == "Leinwand" and k:IsA("BasePart") and not tafeln[k] then
				tafelBauen(k)
				G.tafelNeu(letzterStand)
			elseif k:IsA("Model") and k:GetAttribute("Leben") then
				-- Grundstellung merken: Ein schon bewegtes Modell behält die alte
				local alt = G.alt[k]
				if alt then table.insert(G.dinge, alt) elseif versucht[k] then
					continue -- war schon dran und hat nichts zu bewegen: nicht in jedem Bild von vorn
				elseif happen and neue >= happen then
					G.offen = true -- der Rest kommt im nächsten Bild
				else
					neue += 1
					versucht[k] = true
					aufnehmen(k)
					local d = G.dinge[#G.dinge]
					if d and d.modell == k then G.alt[k] = d end
				end
			elseif k.Name == "Raum" and k:IsA("BasePart") then
				local l = k:FindFirstChild("Flackerlicht")
				if l and l:IsA("PointLight") and not birnen[l] then birnen[l] = { birne = k, hell = l.Brightness, farbe = k.Color, stand = 1, nr = math.floor(k.Position.X + k.Position.Z) } end
			end
		end
	end
end
G.alt = {} :: any -- Modell → Ding (aufgeräumt wird in suchen)
G.NEUE = 24 -- so viele neue Dinge nimmt ein Durchgang höchstens auf: Eine Tribüne voller Zuschauer auf einmal gab einen Hänger
G.offen = false -- sind noch welche übrig? Dann geht es im nächsten Bild weiter

local reihe, bild = 1, 0
local teileListe: { BasePart }, orte: { CFrame } = {}, {}
function G.schritt(t: number)
	G.bewegt = 0
	if Leistung.stufe <= 1 then return end
	bild += 1
	if Leistung.stufe == 2 and bild % 2 == 0 then return end
	local lauf = if Leistung.stufe == 2 then bild // 2 else bild
	local cam = workspace.CurrentCamera
	local n = #G.dinge
	if not cam or n == 0 then return end
	table.clear(teileListe)
	table.clear(orte)
	local auge, blick = cam.CFrame.Position, cam.CFrame.LookVector
	local gesehen = 0
	local hoechstens = G.HOECHSTENS * Leistung.je(1, 0.7, 0.5, 0.35) -- „Auto“ entlastet: weniger auf einmal, reihum
	local enger = Leistung.je(1, 1, 0.8, 0.65)
	while gesehen < n and #teileListe < hoechstens do
		if reihe > n then reihe = 1 end
		local d = G.dinge[reihe]
		reihe += 1
		gesehen += 1
		local r = (if d.bahn then G.flug(d.bahn, t).Position else d.basis.Position) - auge
		local weit = r.Magnitude
		-- nah genug und nicht hinter dem Rücken (ganz Nahes immer)
		local jedes = if d.bahn or weit < ferngrenze then 1 elseif weit < 2 * ferngrenze then 2 else 3
		if jedes > 1 and (lauf + reihe) % jedes ~= 0 then continue end
		if weit < (G.WEIT[d.art] or 100) * (if d.bahn then 1 else enger) and (weit < 12 or r:Dot(blick) > weit * 0.35) and d.teile[1].Parent then
			for _, teil in d.teile do teileListe[#teileListe + 1] = teil end
			BEWEGEN[d.art](d, t, orte)
		end
	end
	G.bewegt = #teileListe
	if G.bewegt > 0 then workspace:BulkMoveTo(teileListe, orte, Enum.BulkMoveMode.FireCFrameChanged) end
end

function G.start()
	Text.beiWechsel(function() -- andere Sprache: Die Tafeln in der Arena stehen nicht unter den Anzeigen, die Text.luau umstellt
		meldungBis = 0
		G.tafelNeu(letzterStand)
	end)
	local wieder = 0
	RunService.RenderStepped:Connect(function(dt: number)
		wieder -= dt
		if wieder <= 0 or G.offen then
			if wieder <= 0 then wieder = 1.5 end
			G.suchen(G.NEUE)
		end
		if meldungBis > 0 and os.clock() >= meldungBis then -- Meldung vorbei: wieder der Spielstand
			meldungBis = 0
			G.tafelNeu(letzterStand)
		end
		G.schritt(os.clock())
		G.flackern(os.clock())
		G.bahnen(os.clock())
	end)
end

return G
