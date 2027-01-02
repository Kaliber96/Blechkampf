--!strict
-- Sprengung (Wunsch: „granaten sollen auch etwas schaden anrichten an wänden und häusern und dem boden, es soll realistisch weggesprengt werden“).
-- Explosionen reißen echte Löcher: Der Server schneidet die Wand auf (shared/Lochform.luau). Was weg ist, ist für alle weg – man sieht hindurch, schießt
-- hindurch und kann, wenn das Loch groß genug ist, hindurchlaufen. Zu sehen macht es der Rechner des Spielers (client/Sprengbild.luau).
--   * dünne Wände (Häuser innen, 1 Stud) bricht ein Treffer durch, dicke erst der zweite oder dritte
--   * was danach in der Luft hinge, stürzt mit ab; von jeder Wand bleibt aber fast die Hälfte stehen
--   * Kisten, Sandsäcke und loses Zeug fliegen ganz weg
--   * die Außenmauer und die Räume der Zombie-Karte bekommen nur Krater (sonst käme man hinaus oder an den Türen vorbei)
--   * nach der Runde steht alles wieder: Die Karte wird neu gebaut. Bei den Zombies heilt das Älteste, wenn es zu viele werden
-- Die Wege der Bots bleiben, wie sie sind: Es wird nur freier, nie enger.
-- Jedes Loch steht als kleiner Ordner mit seinen Maßen in Karte.Loecher. So sieht es auch, wer später dazukommt, und mit der Karte ist es wieder weg.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Form = require(game:GetService("ReplicatedStorage").Shared.Lochform)

local SG = {}
SG.an = true
SG.LOECHER = 70 -- so viele Löcher trägt eine Karte höchstens (danach nur noch Ruß)
SG.KRATER = 28 -- so viele Trichter liegen höchstens am Boden; der älteste verschwindet
SG.TEILE = 420 -- so viele feste Teile dürfen durch das Aufschneiden dazukommen
SG.TAKT = { 6, 1 } -- höchstens so viele Löcher in so vielen Sekunden (Raketenhagel)
SG.REST = 0.45 -- so viel bleibt von einer Wand immer stehen (Anteil ihres Raums)
SG.KISTE = 0.5 -- ist von einer Kiste weniger übrig, fliegt auch der Rest weg
SG.NIEDRIG = 1.2 -- bleibt unter dem Loch weniger stehen, ist auch das weg: Dann kann man hindurchlaufen
SG.loecher, SG.krater, SG.dazu = 0, 0, 0
SG.hoerer = nil :: ((pos: Vector3, art: string) -> ())? -- für die Prüfungen

type Loch = { cf: CFrame, g: Vector3, teil: BasePart, marke: Instance, ab: number, nr: number }
type Wand = { g: Vector3, cf: CFrame, raum: number, weg: number, stuecke: { { k: Form.Kasten, p: BasePart } }, boden: boolean }

local karte: Instance? = nil
local art = "karte" -- "karte", "rk" oder "zm"
local alle: { Instance } = {}
local waende: { [BasePart]: Wand } = {} -- jede angeschnittene Wand, so wie sie war; auch ihre Stücke zeigen hierher
local loecher: { Loch } = {}
local trichter: { Instance } = {}
local ordner: Instance? = nil
local function nichts(): { any } return {} end
local sperrt: () -> { any } = nichts -- Dinge zum Benutzen an den Wänden (Spielereien, .b = Ort): Dort bleibt die Wand heil
SG.kaufen = {} :: { Vector3 } -- Kaufstellen an den Wänden (ZmKauf.luau): Dort bleibt die Wand heil
local netz: { [number]: { BasePart } }? = nil -- lose Zierde und Hüllen, nach Ort
local zuletzt: { number } = {}
local laufend = 0

local ZELLE = 8
local abs, max, min, floor = math.abs, math.max, math.min, math.floor
local function schluessel(x: number, z: number): number return floor(x / ZELLE) * 4096 + floor(z / ZELLE) end
local function kasten(t: Instance): boolean return t:IsA("Part") and t.Shape == Enum.PartType.Block end

-- Die neue Karte steht. alles = alle ihre Teile, wo = gibt die Dinge zum Benutzen
function SG.karte(k: Instance?, wie: string, alles: { Instance }, wo: (() -> { any })?)
	karte, art, alle = k, wie, alles
	sperrt = wo or nichts
	waende, loecher, trichter, netz, zuletzt, ordner = {}, {}, {}, nil, {}, nil
	SG.loecher, SG.krater, SG.dazu, laufend = 0, 0, 0, 0
	SG.kaufen = {}
end

-- Alles Lose nach Ort sortiert, einmal je Karte beim ersten Knall (wenige Millisekunden)
local function einteilen(): { [number]: { BasePart } }
	local n = netz
	if n then return n end
	n = {}
	for _, t in alle do
		if not t:IsA("BasePart") or t.Parent == nil then continue end
		local name = t.Name
		if name == "Boden" or name == "Sperre" or name == "Luft" or name == "Mauer" or name == "Wand" or name == "Innenwand" then continue end
		local g = t.Size
		if max(g.X, g.Z) > 40 then continue end
		local p = t.Position
		local s = schluessel(p.X, p.Z)
		local l = (n :: any)[s]
		if l then table.insert(l, t) else (n :: any)[s] = { t } end
	end
	netz = n
	return n :: any
end
local function nahe(pos: Vector3, weit: number): { BasePart }
	local n = einteilen()
	local l: { BasePart } = {}
	for x = floor((pos.X - weit) / ZELLE), floor((pos.X + weit) / ZELLE) do
		for z = floor((pos.Z - weit) / ZELLE), floor((pos.Z + weit) / ZELLE) do
			for _, t in n[x * 4096 + z] or {} do
				if t.Parent and abs(t.Position.Y - pos.Y) < weit + 4 then table.insert(l, t) end
			end
		end
	end
	return l
end

local function merken(name: string, eig: { [string]: any }): Instance
	local o = ordner
	if not o or o.Parent ~= karte then
		o = Instance.new("Folder");
		(o :: Instance).Name = "Loecher";
		(o :: Instance).Parent = karte
		ordner = o
	end
	laufend += 1
	local c = Instance.new("Folder")
	c.Name = name
	for k, v in eig do c:SetAttribute(k, v) end
	c:SetAttribute("Nr", laufend)
	c.Parent = o
	return c
end

-- In welcher Wand steckt dieses Teil? (Beim ersten Loch wird sie vermessen.)
local function wandVon(p: BasePart): Wand
	local w = waende[p]
	if not w then
		local g = p.Size
		w = { g = g, cf = p.CFrame, raum = Form.raum(g), weg = 0, stuecke = { { k = { m = Vector3.zero, g = g }, p = p } }, boden = p.Position.Y - g.Y / 2 < 0.5 }
		waende[p] = w
	end
	return w
end

-- Was nach dem Schnitt nirgends mehr aufliegt, stürzt ab. Halt geben der Boden (bei Wänden, die darauf stehen), sonst jedes Ende der alten Wand
local function haltlos(w: Wand): { number }
	local st = w.stuecke
	local fest: { [number]: boolean } = {}
	local offen: { number } = {}
	for i, s in st do
		local k = s.k
		local unten = k.m.Y - k.g.Y / 2 <= -w.g.Y / 2 + 0.05
		local ende = k.m.X - k.g.X / 2 <= -w.g.X / 2 + 0.05 or k.m.X + k.g.X / 2 >= w.g.X / 2 - 0.05 or k.m.Z - k.g.Z / 2 <= -w.g.Z / 2 + 0.05 and w.g.Z > w.g.X or k.m.Z + k.g.Z / 2 >= w.g.Z / 2 - 0.05 and w.g.Z > w.g.X
		if unten or (not w.boden and (ende or k.m.Y + k.g.Y / 2 >= w.g.Y / 2 - 0.05)) then
			fest[i] = true
			table.insert(offen, i)
		end
	end
	while #offen > 0 do
		local i = table.remove(offen) :: number
		for j, s in st do
			if not fest[j] and Form.beruehrt(st[i].k, s.k) then
				fest[j] = true
				table.insert(offen, j)
			end
		end
	end
	local l: { number } = {}
	for i = #st, 1, -1 do
		if not fest[i] then table.insert(l, i) end
	end
	return l
end

local function wegnehmen(w: Wand, i: number)
	local s = w.stuecke[i]
	w.weg += Form.raum(s.k.g)
	table.remove(w.stuecke, i)
	waende[s.p] = nil
	s.p:Destroy()
	SG.dazu -= 1
end

-- Ein Loch aus der Wand schneiden. lo/hi in den Achsen der GANZEN Wand, folge = Reihenfolge der Schnitte. Gibt das Loch zurück, wie es wurde
local function schneiden(w: Wand, lo: Vector3, hi: Vector3, folge: { number }, mini: Vector3): boolean
	local neu: { { k: Form.Kasten, p: BasePart } } = {}
	local getroffen = false
	for i = #w.stuecke, 1, -1 do
		local s = w.stuecke[i]
		local rest = Form.rest(s.k.g, lo - s.k.m, hi - s.k.m, folge, mini)
		if not rest then continue end
		getroffen = true
		table.remove(w.stuecke, i)
		local blieb = 0
		-- das größte Stück behält das alte Teil (andere Programme kennen es), die anderen sind Abdrücke davon
		table.sort(rest, function(a, b) return Form.raum(a.g) > Form.raum(b.g) end)
		if #rest == 0 then
			waende[s.p] = nil
			s.p:Destroy()
			SG.dazu -= 1
		end
		for j, k in rest do
			local p = s.p
			if j > 1 then
				p = s.p:Clone()
				waende[p] = w
				SG.dazu += 1
			end
			local m = s.k.m + k.m
			p.Size = k.g
			p.CFrame = w.cf * CFrame.new(m)
			if j > 1 then p.Parent = s.p.Parent end
			blieb += Form.raum(k.g)
			table.insert(neu, { k = { m = m, g = k.g }, p = p })
		end
		w.weg += Form.raum(s.k.g) - blieb
	end
	for _, s in neu do table.insert(w.stuecke, s) end
	return getroffen
end

-- Wie viel ginge verloren? (grob: das Loch, soweit es in den Stücken liegt)
local function verlust(w: Wand, lo: Vector3, hi: Vector3): number
	local n = 0
	for _, s in w.stuecke do
		local a, b = s.k.m - s.k.g / 2, s.k.m + s.k.g / 2
		n += max(0, min(b.X, hi.X) - max(a.X, lo.X)) * max(0, min(b.Y, hi.Y) - max(a.Y, lo.Y)) * max(0, min(b.Z, hi.Z) - max(a.Z, lo.Z))
	end
	return n
end

local darin = Form.darin

local BLEIBT: { [string]: boolean } = { Lichthof = true, Streifen = true, Fuge = true, Kante = true, Mauerkrone = true, Mauerlicht = true, Pfeiler = true, Pfeilerlicht = true, RaumHuelle = false }
local function lose(t: BasePart): boolean
	return t.Parent ~= nil and not BLEIBT[t.Name] and t:GetAttribute("Leben") == nil and (t.Parent :: Instance):GetAttribute("Leben") == nil
end

-- Zierde im Loch
local function zierdeWeg(cf: CFrame, g: Vector3)
	for _, t in nahe(cf.Position, max(g.X, g.Y) / 2 + 12) do
		if t.Name ~= "Huelle" and not t.CanCollide and lose(t) then Form.zierde(t, cf, g) end
	end
end

-- Loses Zeug fliegt weg: kleine Dinge mit eigenem Körper (Hülle) nahe am Einschlag, mitsamt allem, was man von ihnen sieht. Nie bleibt ein unsichtbarer Körper stehen
local function zeugWeg(pos: Vector3, weit: number): number
	local n = 0
	local l = nahe(pos, weit + 4)
	local weg: { BasePart } = {}
	for _, t in l do
		if not t.CanCollide or not lose(t) then continue end
		local name = t.Name
		if not (name == "Huelle" or (art == "rk" and name == "Feld") or name == "Kiste") then continue end
		local s = t.Size
		if name == "Feld" and (t.Position.Y + s.Y / 2 < 0.75 or t.Position.Y - s.Y / 2 < -0.5) then continue end -- Stege und Grabenwände: Dort laufen die Bots
		if max(s.X, s.Y, s.Z) <= weit * 1.7 and (t.Position - pos).Magnitude <= weit then table.insert(weg, t) end
	end
	-- Nachbarn, die danach nackt dastünden, gehen mit: höchstens zwei Runden
	for _ = 1, 2 do
		for _, h in weg do
			if h.Parent == nil then continue end
			local cf, g = h.CFrame, h.Size
			n += 1
			if n <= 10 then merken("Weg", { Ort = cf, Groesse = g, Farbe = h.Color, Stoff = h.Material.Name, Her = pos }) end
			for _, t in l do
				if t.Parent and not t.CanCollide and lose(t) and max(t.Size.X, t.Size.Y, t.Size.Z) <= max(g.X, g.Y, g.Z) * 1.4 + 0.6 and darin(cf, g, t.Position, 0.35) then t:Destroy() end
			end
			h:Destroy()
		end
		weg = {}
		for _, h in l do
			if h.Parent == nil or h.Name ~= "Huelle" or (h.Position - pos).Magnitude > weit * 1.6 then continue end
			local sichtbar = false
			for _, t in l do
				if t.Parent and not t.CanCollide and t.Transparency < 0.6 then
					local q = h.CFrame:PointToObjectSpace(t.Position)
					local s, r = h.Size, max(t.Size.X, t.Size.Y, t.Size.Z) / 2
					if abs(q.X) < s.X / 2 + r and abs(q.Y) < s.Y / 2 + r and abs(q.Z) < s.Z / 2 + r then
						sichtbar = true
						break
					end
				end
			end
			if not sichtbar then table.insert(weg, h) end
		end
		if #weg == 0 then break end
	end
	return n
end

local function gesperrt(pos: Vector3, weit: number): boolean
	for _, d in sperrt() do
		if (d.b.Position - pos).Magnitude < weit then return true end
	end
	for _, p in SG.kaufen do
		if (p - pos).Magnitude < weit + 2.5 then return true end
	end
	return false
end

-- Das Loch in so einem Haus bekommt einen Grund und vier Seiten aus gebrochenem Mauerwerk: Nirgends schaut man ins Leere, wo in Wahrheit etwas Festes ist
local function auskleiden(cf: CFrame, g: Vector3, farbe: Color3, stoff: Enum.Material, wohin: Instance?)
	local dunkel = farbe:Lerp(Color3.fromRGB(38, 34, 32), 0.55)
	local d = 0.14
	for _, x in {
		{ Vector3.new(g.X, g.Y, d), Vector3.new(0, 0, -g.Z / 2 + d / 2) },
		{ Vector3.new(d, g.Y, g.Z), Vector3.new(-g.X / 2 + d / 2, 0, 0) }, { Vector3.new(d, g.Y, g.Z), Vector3.new(g.X / 2 - d / 2, 0, 0) },
		{ Vector3.new(g.X, d, g.Z), Vector3.new(0, -g.Y / 2 + d / 2, 0) }, { Vector3.new(g.X, d, g.Z), Vector3.new(0, g.Y / 2 - d / 2, 0) },
	} do
		local t = Instance.new("Part")
		t.Name, t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = "RaumHuelle", true, false, false, false, false
		t.Size, t.CFrame = x[1], cf * CFrame.new(x[2])
		t.Color, t.Material = dunkel, stoff
		t.Parent = wohin
	end
end

-- Ein Loch in EIN Teil. halb = halbe Breite, tief = so weit hinein
local function loch(p: BasePart, pos: Vector3, halb: number, tief: number, jetzt: number): boolean
	local w = wandVon(p)
	local q = w.cf:PointToObjectSpace(pos)
	local h = w.g / 2
	-- nächster Punkt auf der Oberfläche und die Seite, von der es kommt
	local n = Vector3.new(math.clamp(q.X, -h.X, h.X), math.clamp(q.Y, -h.Y, h.Y), math.clamp(q.Z, -h.Z, h.Z))
	local d = q - n
	local i, s = 1, 1
	if d.Magnitude > 0.001 then
		i = if abs(d.X) >= abs(d.Y) and abs(d.X) >= abs(d.Z) then 1 elseif abs(d.Z) >= abs(d.Y) then 3 else 2
		s = if Form.achse(d, i) >= 0 then 1 else -1
	else -- mitten darin: die nächste Seite
		local best = math.huge
		for a = 1, 3 do
			local rand = Form.achse(h, a) - abs(Form.achse(q, a))
			if rand < best then best, i, s = rand, a, if Form.achse(q, a) >= 0 then 1 else -1 end
		end
	end
	local kiste = p.Name == "Kiste" or p.Name == "Feld"
	if i == 2 and not kiste then return false end -- Oberkante einer Mauer oder ein Dach: nur Ruß
	local dicke = Form.achse(w.g, i)
	local grenze = if p.Name == "Mauer" or art == "zm" then min(1.1, dicke * 0.45) elseif p.Transparency >= 0.9 then 1.6 else math.huge
	tief = min(tief, grenze)
	if grenze == math.huge and dicke - tief < 0.55 then tief = dicke end
	if w.weg > 0 and grenze == math.huge then -- da war schon eins: Es geht von dessen Grund aus weiter hinein
		for _, l in loecher do
			if waende[l.teil] == w and darin(l.cf, l.g, pos, 0.9) then tief = min(dicke, tief + l.g.Z) break end
		end
		if dicke - tief < 0.55 then tief = dicke end
	end
	local quer = if i == 1 then 3 else 1 -- Achse entlang der Wand
	local function vek(a: number, y: number, t: number): Vector3
		return if i == 1 then Vector3.new(t, y, a) elseif i == 3 then Vector3.new(a, y, t) else Vector3.new(a, t, y)
	end
	local mq, my = Form.achse(n, quer), if i == 2 then n.Z else n.Y
	local hoch = halb * 0.92
	local y0, y1 = my - hoch, my + hoch
	local durch = tief >= dicke - 0.01
	if i ~= 2 and y0 + h.Y < (if w.boden then SG.NIEDRIG else 0.5) then y0 = -h.Y end
	local aussen, innen = s * (Form.achse(h, i) + 0.02), s * (Form.achse(h, i) - tief)
	local t0, t1 = min(aussen, innen), max(aussen, innen)
	local lo, hi = vek(mq - halb, y0, t0), vek(mq + halb, y1, t1)
	local raum = verlust(w, lo, hi)
	if raum < 0.15 then return false end
	if not kiste and w.weg + raum > w.raum * (1 - SG.REST) then return false end
	-- Fenster mit Räumen dahinter: Das Glas zerspringt (client/Sprengbild.luau), die Wand bleibt
	local f = 1
	while p:GetAttribute("Fenster" .. f) do
		local v: Vector3 = p:GetAttribute("Fenster" .. f) :: any
		local u = w.cf:PointToObjectSpace(Vector3.new(v.X, pos.Y, v.Z))
		if abs(Form.achse(u, quer) - mq) < v.Y / 2 + halb and abs(Form.achse(u, i) - Form.achse(n, i)) < 2 then return false end
		f += 1
	end
	local mini = vek(0.4, if i == 2 then 0.4 else 0.5, 0.4)
	-- Kreuzform statt Kasten: oben und unten schmaler, das wirkt rund. Nur bei großen Löchern, sonst reichen die Brocken am Rand
	local hohl = p.Transparency >= 0.9 -- Haus mit Räumen: Zu sehen sind nur dünne Platten, der Körper dahinter ist unsichtbar
	local rund = halb > 1.7 and not hohl and SG.dazu < SG.TEILE * 0.7
	local folge = if i == 2 then { 1, 3, 2 } else { quer, 2, i }
	local da = false
	if rund then
		da = schneiden(w, vek(mq - halb, max(y0, my - hoch * 0.58), t0), vek(mq + halb, min(y1, my + hoch * 0.58), t1), folge, mini)
		if schneiden(w, vek(mq - halb * 0.62, y0, t0), vek(mq + halb * 0.62, y1, t1), folge, mini) then da = true end
	else
		da = schneiden(w, lo, hi, folge, mini)
	end
	if not da then return false end
	local mitte = w.cf * CFrame.new(vek(mq, (y0 + y1) / 2, (t0 + t1) / 2))
	-- Z zeigt aus der Wand heraus
	local raus = w.cf:VectorToWorldSpace(vek(0, 0, s))
	local auf = if i == 2 then w.cf:VectorToWorldSpace(Vector3.zAxis) else w.cf.UpVector
	local cf = CFrame.fromMatrix(mitte.Position, auf:Cross(raus), auf, raus)
	local g = Vector3.new(halb * 2, y1 - y0, t1 - t0)
	local farbe, material, variante = p.Color, p.Material, p.MaterialVariant
	local stoff = material.Name
	local weg: { number } = haltlos(w)
	for _, nr in weg do wegnehmen(w, nr) end
	if kiste and w.weg > w.raum * (1 - SG.KISTE) then
		for nr = #w.stuecke, 1, -1 do wegnehmen(w, nr) end
		zierdeWeg(w.cf, w.g + Vector3.new(0.8, 0.8, 0.8))
		merken("Weg", { Ort = w.cf, Groesse = w.g, Farbe = farbe, Stoff = stoff, Variante = variante, Her = pos })
	else
		if art ~= "zm" then zierdeWeg(cf, Vector3.new(g.X, g.Y, g.Z + 1.2)) end
		if hohl then auskleiden(cf, g, farbe, material, karte) end
		local marke = merken("Loch", { Ort = cf, Groesse = g, Farbe = farbe, Stoff = stoff, Variante = variante, Durch = durch, Rund = rund, Unten = w.boden and y0 <= -h.Y + 0.01, Sturz = #weg, Her = pos })
		table.insert(loecher, { cf = cf, g = g, teil = if p.Parent then p else (if w.stuecke[1] then w.stuecke[1].p else p), marke = marke, ab = jetzt, nr = laufend })
	end
	SG.loecher += 1
	return true
end

-- Heilt das älteste Loch samt allen anderen in derselben Wand (nur Zombie-Karte: Dort steht die Karte das ganze Match)
local function heilen()
	local l = loecher[1]
	if not l then return end
	local w = waende[l.teil]
	if w then
		local p = l.teil
		for _, s in w.stuecke do
			if s.p ~= p then
				waende[s.p] = nil
				s.p:Destroy()
				SG.dazu -= 1
			end
		end
		p.Size, p.CFrame = w.g, w.cf
		waende[p] = nil
	end
	for i = #loecher, 1, -1 do
		local x = loecher[i]
		if i == 1 or (w and x.teil == l.teil) then
			x.marke:Destroy()
			table.remove(loecher, i)
		end
	end
end

local function narbe(pos: Vector3, halb: number, was: OverlapParams, kennt: BasePart?)
	local p: BasePart? = kennt
	if not p then
		for _, x in workspace:GetPartBoundsInRadius(pos, halb * 0.7, was) do
			if x.Name == "Wand" and x.CanCollide and x.Transparency < 0.9 then
				p = x
				break
			end
		end
	end
	if not p or #trichter >= SG.KRATER then return end
	local m = (p :: BasePart).Position
	local hin = Vector3.new(m.X - pos.X, 0, m.Z - pos.Z)
	local q = (p :: BasePart).CFrame:PointToObjectSpace(pos)
	local h = (p :: BasePart).Size / 2
	local k = (p :: BasePart).CFrame:PointToWorldSpace(Vector3.new(math.clamp(q.X, -h.X, h.X), math.clamp(q.Y, -h.Y, h.Y), math.clamp(q.Z, -h.Z, h.Z))) - pos
	if kasten(p :: BasePart) and Vector3.new(k.X, 0, k.Z).Magnitude > 0.02 then hin = Vector3.new(k.X, 0, k.Z) end
	if hin.Magnitude < 0.01 then return end
	local strahl = RaycastParams.new()
	strahl.FilterType = Enum.RaycastFilterType.Include
	strahl.FilterDescendantsInstances = { p :: BasePart }
	local t = workspace:Raycast(pos - hin.Unit * 0.5, hin.Unit * (halb + 1.5), strahl)
	if not t or abs(t.Normal.Y) > 0.5 then return end
	table.insert(trichter, merken("Narbe", { Ort = CFrame.lookAt(t.Position, t.Position - t.Normal), Weite = halb, Farbe = (p :: BasePart).Color, Stoff = (p :: BasePart).Material.Name, Variante = (p :: any).MaterialVariant or "" }))
end

-- Eine Explosion. radius = ihre Reichweite, wie = "granate", "rakete", "gross"
function SG.knall(pos: Vector3, radius: number, wie: string?)
	local k = karte
	if not SG.an or not k or k.Parent == nil then return end
	local jetzt = os.clock()
	for i = #zuletzt, 1, -1 do
		if jetzt - zuletzt[i] > SG.TAKT[2] or jetzt < zuletzt[i] then table.remove(zuletzt, i) end
	end
	if #zuletzt >= SG.TAKT[1] then return end
	table.insert(zuletzt, jetzt)
	local halb = math.clamp(radius * 0.24, 0.8, 5.2)
	local tief = math.clamp(radius * 0.21, 0.6, 5)
	-- 1. Trichter im Boden
	local unten = RaycastParams.new()
	unten.FilterType = Enum.RaycastFilterType.Include
	unten.FilterDescendantsInstances = { k }
	local t = workspace:Raycast(pos + Vector3.new(0, 0.6, 0), Vector3.new(0, -min(5, 2 + halb), 0), unten)
	if t and t.Normal.Y > 0.9 and (t.Instance.Name == "Boden" or t.Instance.Name == "Decke") then
		while #trichter >= SG.KRATER do (table.remove(trichter, 1) :: Instance):Destroy() end
		table.insert(trichter, merken("Trichter", { Ort = CFrame.new(t.Position), Weite = halb * 1.15, Farbe = t.Instance.Color, Stoff = t.Instance.Material.Name, Variante = (t.Instance :: any).MaterialVariant or "" }))
		SG.krater = #trichter
	end
	if art == "zm" then
		while #loecher >= SG.LOECHER do heilen() end
	end
	if #loecher >= SG.LOECHER or SG.dazu >= SG.TEILE or gesperrt(pos, halb + 2) then return end
	-- 2. Loses Zeug
	if art ~= "zm" then zeugWeg(pos, halb * 1.5) end
	-- 3. Wände: alles Feste in Reichweite, die nächsten zuerst
	local nah = OverlapParams.new()
	nah.FilterType = Enum.RaycastFilterType.Include
	nah.FilterDescendantsInstances = { k }
	local l: { BasePart } = {}
	for _, p in workspace:GetPartBoundsInRadius(pos, halb * 0.9, nah) do
		local n = p.Name
		if (n == "Wand" or n == "Innenwand" or n == "Mauer" or (n == "Kiste" and art ~= "zm") or (n == "Feld" and art == "rk" and p.Position.Y + p.Size.Y / 2 > 0.75 and p.Position.Y - p.Size.Y / 2 > -0.5)) and p.CanCollide and p.Anchored and kasten(p) then table.insert(l, p) end
	end
	local function weit(p: BasePart): number
		local q, h = p.CFrame:PointToObjectSpace(pos), p.Size / 2
		return Vector3.new(max(0, abs(q.X) - h.X), max(0, abs(q.Y) - h.Y), max(0, abs(q.Z) - h.Z)).Magnitude
	end
	local ab: { [BasePart]: number } = {}
	for _, p in l do ab[p] = weit(p) end
	table.sort(l, function(a, b) return ab[a] < ab[b] end)
	local fertig: { [Wand]: boolean } = {}
	local n = 0
	for _, p in l do
		if n >= 2 or p.Parent == nil then continue end
		local w = waende[p]
		if w and fertig[w] then continue end
		local d = ab[p]
		if loch(p, pos, halb * (1 - 0.35 * d / halb), tief * (1 - 0.6 * d / halb), jetzt) then
			n += 1
			local v = waende[p]
			if v then fertig[v] = true end
		end
	end
	-- 4. Runde Türme und Fenster halten: Dort bleibt eine Narbe aus abgeplatztem Putz
	if n == 0 and art ~= "zm" then narbe(pos, halb, nah, l[1]) end
	if SG.hoerer then SG.hoerer(pos, wie or "granate") end
end

-- Schummel-Schutz (Karten.imMauerwerk): Die Liste der Wände weiß nichts von den Löchern. Nahe an einem zählt, was wirklich noch steht
function SG.frei(pos: Vector3): boolean
	local k = karte
	if not k or #loecher == 0 and SG.loecher == 0 then return false end
	local nah = false
	for _, l in loecher do
		if (l.cf.Position - pos).Magnitude < 9 then
			nah = true
			break
		end
	end
	if not nah then return false end
	local was = OverlapParams.new()
	was.FilterType = Enum.RaycastFilterType.Include
	was.FilterDescendantsInstances = { k }
	for _, p in workspace:GetPartBoundsInRadius(pos, 0.1, was) do
		if p.CanCollide then return false end
	end
	return true
end
function SG.liste(): { Loch } return loecher end

return SG
