--!strict
-- Raketenkrieg: was an den Bauten lebt – Bruchstellen in Stufen, Aufbau und Ausbau in Bewegung, Hülsen und heiße Rohre der Türme, Warnlichter am Startschacht.
-- Basenbild.luau und Kaufbau.luau rufen es auf; b ist ihr Bauwerk (siehe dort, „aufstellen“). Alles nur fürs Auge: Der Klotz des Servers steht vom ersten
-- Augenblick an da, wo er hingehört.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Effekte = require(script.Parent.Effekte)
local K = require(script.Parent.Effektkasten)
local W = Effekte.bausteine

local R = {}
local rgb, PI = Color3.fromRGB, math.pi
local NEON, GLATT, METALL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal
local GLUEHT = rgb(255, 96, 40)
local NULL = CFrame.new()

-- ---------- Schadensstufen ----------
-- Echter Bruch statt gemalter Risse. Jede Stelle wächst: 1 Putz ab, ein paar Krümel · 2 dazu ein dunkles Loch, Ziegel, erster Ruß · 3 größer, Stahlstäbe ragen
-- heraus, Brocken davor · 4 sehr groß, innen glimmt es, dicker Ruß, ein Haufen Schutt. (Rauch, Funken und Feuer dazu macht Basenbild.luau)
R.AB = { 0.85, 0.67, 0.5, 0.34 }
R.FLAECHEN = { { 1, 1, 2, 2 }, { 2, 2, 2, 3 }, { 2, 2, 3, 3 } } -- so viele Wände haben eine Bruchstelle, je Grafik-Stufe und Schadensstufe
R.BRUCH = { 0.5, 0.68, 0.85, 1 } -- so groß ist sie, je Schadensstufe
function R.stufe(leben: number): number
	for i = 4, 1, -1 do if leben < R.AB[i] then return i end end
	return 0
end
-- x, y: Mitte der Bruchstelle auf der Wand · raum: so weit ist ringsum Platz · vor: So weit steht dort eine flache Zierleiste vor, die Bruchstelle liegt darüber
type Wand = { mitte: Vector3, n: Vector3, breit: number, hoch: number, wert: number, farbe: Color3, stoff: Enum.Material, x: number, y: number, raum: number, vor: number }
local FLACH = 0.4 -- was weniger weit vorsteht, geht mit kaputt; dickere Dinge (Lüfter, Dächer) verdecken die Stelle
local RINGE = { 1, 0.75, 0.5 }
local function platzSuchen(b: any, w: Wand, selbst: BasePart)
	local lage = CFrame.lookAt(w.mitte, w.mitte + w.n)
	local nah: { { q: BasePart, d: Vector3 } } = {}
	local weit = math.max(w.breit, w.hoch) * 0.75
	for _, q in b.fest do
		if q ~= selbst and q.Transparency < 0.5 and (q.Position - w.mitte).Magnitude < weit + q.Size.Magnitude / 2 then table.insert(nah, { q = q, d = q.CFrame:VectorToObjectSpace(w.n) }) end
	end
	-- Wie weit steht an diesem Punkt etwas vor? (bis 3 Studs vor der Wand)
	local function tiefe(x: number, y: number): number
		if math.abs(x) > w.breit / 2 or math.abs(y) > w.hoch / 2 then return 9 end
		local punkt = lage * Vector3.new(x, y, 0)
		local meist: number = 0
		for _, k in nah do
			local o, h, d = k.q.CFrame:PointToObjectSpace(punkt), k.q.Size / 2, k.d
			local t0: number, t1: number = 0, 3
			for _, e: { number } in { { o.X, h.X, d.X }, { o.Y, h.Y, d.Y }, { o.Z, h.Z, d.Z } } do
				if math.abs(e[3]) < 0.001 then
					if math.abs(e[1]) > e[2] then t1 = -1 end
				else
					local u, v = (-e[2] - e[1]) / e[3], (e[2] - e[1]) / e[3]
					t0, t1 = math.max(t0, math.min(u, v)), math.min(t1, math.max(u, v))
				end
			end
			if (t1 :: number) > (t0 :: number) then meist = math.max(meist, t1 :: number) end
		end
		return meist
	end
	local voll = math.min(w.breit, w.hoch) * 0.46
	for _, o in { { 0, 0 }, { 0, 0.22 }, { 0, -0.22 }, { 0.25, 0 }, { -0.25, 0 } } do
		local x, y = o[1] * w.breit, o[2] * w.hoch
		local mitte = tiefe(x, y)
		if mitte > FLACH then continue end
		for _, anteil in RINGE do
			local r = voll * anteil
			if r <= w.raum then break end
			local frei, vor = 0, mitte
			for i = 0, 5 do
				local t = tiefe(x + math.cos(i * PI / 3) * r, y + math.sin(i * PI / 3) * r)
				if t <= FLACH then
					frei += 1
					vor = math.max(vor, t)
				end
			end
			if frei >= 5 then
				w.x, w.y, w.raum, w.vor = x, y, r, vor
				break
			end
		end
		if w.raum >= voll then return end
	end
end
-- Die Wände, auf denen eine Bruchstelle zu sehen ist: große, gerade, außen liegende Flächen der festen Teile, erst je Himmelsrichtung die beste
local function waende(b: any): { Wand }
	type Paar = { w: Wand, p: BasePart }
	local l: { Paar } = {}
	local fest: { BasePart } = b.fest
	for _, p in fest do
		if p.ClassName ~= "Part" or (p :: Part).Shape ~= Enum.PartType.Block or p.Transparency > 0.3 or p.Material == NEON or p.CFrame.UpVector.Y < 0.99 or p.Size.Y < 1.2 or p:FindFirstChildOfClass("SpecialMesh") then continue end
		local g, cf = p.Size, p.CFrame
		for i = 0, 3 do
			local quer = i % 2 == 0
			local breit = if quer then g.X else g.Z
			if breit < 1.5 then continue end
			local n = (if quer then cf.LookVector else cf.RightVector) * (if i < 2 then 1 else -1)
			local mitte = cf.Position + n * ((if quer then g.Z else g.X) / 2 + 0.03)
			if (mitte - b.ort.Position):Dot(n) < 0.5 then continue end
			table.insert(l, { p = p, w = { mitte = mitte, n = n, breit = breit, hoch = g.Y, wert = math.min(breit, 7) * math.min(g.Y, 7), farbe = p.Color, stoff = p.Material, x = 0, y = 0, raum = 0, vor = 0 } })
		end
	end
	local function vor(x: Wand, y: Wand): boolean
		return if x.wert ~= y.wert then x.wert > y.wert else x.mitte.X * 3 + x.mitte.Z + x.n.X * 7 < y.mitte.X * 3 + y.mitte.Z + y.n.X * 7
	end
	table.sort(l, function(x: Paar, y: Paar): boolean return vor(x.w, y.w) end)
	local gut: { Wand } = {}
	for i, q in l do
		if i > 24 then break end
		platzSuchen(b, q.w, q.p)
		q.w.wert = q.w.raum
		if q.w.raum > 0.4 then table.insert(gut, q.w) end
	end
	table.sort(gut, vor)
	local erst: { Wand }, rest: { Wand }, da: { [string]: boolean } = {}, {}, {}
	for _, w in gut do
		local r = math.round(w.n.X) .. "/" .. math.round(w.n.Z)
		if da[r] then table.insert(rest, w) else
			da[r] = true
			table.insert(erst, w)
		end
	end
	for _, w in rest do table.insert(erst, w) end
	return erst
end
local PUTZHELL, PUTZDUNKEL, SPLITTER, LOCH, ROST, ZIEGEL = rgb(186, 176, 160), rgb(112, 104, 94), rgb(150, 112, 72), rgb(17, 15, 15), rgb(104, 80, 68), { rgb(150, 82, 62), rgb(124, 68, 54), rgb(168, 102, 78) }
local STEIN, BACKSTEIN, HOLZ = Enum.Material.Concrete, Enum.Material.Brick, Enum.Material.Wood
-- Was unter der Oberfläche zum Vorschein kommt: rand = Bruchkante, innen = darunter, stueck = einzelne Brocken am Lochrand und im Schutt, stab = Stahlstäbe im Loch
type Bruchart = { rand: Color3?, randStoff: Enum.Material, innen: Color3, innenStoff: Enum.Material, stueck: { Color3 }, stab: boolean }
local MAUER: Bruchart = { rand = nil, randStoff = STEIN, innen = ZIEGEL[1], innenStoff = BACKSTEIN, stueck = ZIEGEL, stab = true }
local BLECH: Bruchart = { rand = rgb(146, 140, 134), randStoff = METALL, innen = rgb(78, 62, 54), innenStoff = METALL, stueck = { rgb(116, 112, 112), rgb(92, 78, 70), rgb(134, 128, 122) }, stab = true }
local BRETT: Bruchart = { rand = SPLITTER, randStoff = HOLZ, innen = SPLITTER:Lerp(LOCH, 0.45), innenStoff = HOLZ, stueck = { SPLITTER, SPLITTER:Lerp(LOCH, 0.2), SPLITTER:Lerp(LOCH, 0.35) }, stab = false }
local SACK: Bruchart = { rand = rgb(206, 182, 134), randStoff = STEIN, innen = rgb(168, 142, 98), innenStoff = STEIN, stueck = { rgb(190, 164, 116), rgb(176, 150, 104), rgb(204, 180, 132) }, stab = false }
local function bruchart(b: any, stoff: Enum.Material): Bruchart
	if stoff == Enum.Material.Leather then return SACK end
	if stoff == HOLZ or stoff == Enum.Material.WoodPlanks then return BRETT end
	if b.art ~= "kern" and b.art ~= "lager" and (stoff == METALL or stoff == Enum.Material.DiamondPlate or stoff == Enum.Material.CorrodedMetal) then return BLECH end
	return MAUER
end
-- Was herausgebrochen ist, liegt davor: klein, niemand bleibt daran hängen
local function schutt(b: any, lage: CFrame, mitteX: number, mass: number, art: Bruchart, putz: Color3, stand: number, g: number, zu: () -> number)
	local boden: number = b.ort.Position.Y
	for i = 1, math.ceil(({ 3, 6, 10, 15 })[stand] * (if g >= 3 then 1 elseif g == 2 then 0.6 else 0.34)) do
		local gr = 0.3 + zu() * 0.28
		local p = W.teil("Bruchbrocken", nil, art.randStoff)
		p.Size = Vector3.new(gr, gr * 0.7, gr * 0.85)
		p.Color = if i % 3 == 0 then art.stueck[i % 2 + 1] else putz:Lerp(LOCH, (i % 4) * 0.12)
		local seit = (zu() + zu() - 1) * (mass * 0.5 + 0.6)
		local platz: Vector3? = nil
		for schritt = 0, 3 do -- vor der Wand auf den Boden; steht dort noch etwas (Sockel), ein Stück weiter vorn
			local o = lage * Vector3.new(mitteX + seit, 0, -(0.35 + schritt * 0.6 + zu() * (0.3 + stand * 0.25)))
			local v3 = Vector3.new(o.X, boden + gr * 0.3, o.Z)
			local steckt = false
			for _, q in b.fest do
				local v, h = q.CFrame:PointToObjectSpace(v3), q.Size / 2
				if math.abs(v.X) < h.X and math.abs(v.Y) < h.Y and math.abs(v.Z) < h.Z then
					steckt = true
					break
				end
			end
			if not steckt then
				platz = v3
				break
			end
		end
		if not platz then continue end
		p.CFrame = CFrame.new(platz) * CFrame.Angles((zu() - 0.5) * 0.7, zu() * 6.28, (zu() - 0.5) * 0.7)
		p.Parent = b.modell
		table.insert(b.risse, p)
	end
end
local function bruch(b: any, w: Wand, saat: number, stand: number)
	-- immer dieselbe Stelle am selben Bau: eigener kleiner Zufall. Je Schadensstufe wächst sie, statt zu springen
	local s = saat
	local function zu(): number
		s = (s * 48271) % 2147483647
		return s / 2147483647
	end
	local g: number = if w.raum < 1.3 then math.max(1, b.guete - 1) else b.guete -- kleine Wände brauchen weniger Teile
	local lage = CFrame.lookAt(w.mitte, w.mitte + w.n) * CFrame.new(0, 0, -w.vor) -- −Z zeigt nach draußen
	local mass = w.raum * 2 * R.BRUCH[stand]
	local lang = math.clamp(w.hoch * 0.8 / (w.raum * 2), 1, 1.3) -- auf hohen Wänden höher als breit
	local function dazu(p: Part)
		p.Parent = b.modell
		table.insert(b.risse, p)
	end
	-- Ein flaches Stück auf der Wand; tief = so weit steht es vor. Ragt nie über die Wand hinaus
	local function stueck(x: number, y: number, breit: number, hoch: number, winkel: number, tief: number, farbe: Color3, stoff: Enum.Material?): Part
		local c, d = math.abs(math.cos(winkel)), math.abs(math.sin(winkel))
		local rx, ry = (breit * c + hoch * d) / 2, (breit * d + hoch * c) / 2
		local eng = math.min(1, (w.breit / 2 - 0.05) / rx, (w.hoch / 2 - 0.05) / ry)
		rx, ry = rx * eng, ry * eng
		local p = W.teil("Bruch", nil, stoff or GLATT)
		p.Size = Vector3.new(breit * eng, hoch * eng, 0.06)
		p.Color = farbe
		p.CFrame = lage * CFrame.new(math.clamp(w.x + x, -w.breit / 2 + rx, w.breit / 2 - rx), math.clamp(w.y + y * lang, -w.hoch / 2 + ry, w.hoch / 2 - ry), -tief) * CFrame.Angles(0, 0, winkel)
		dazu(p)
		return p
	end
	-- Eine rundliche, ungleichmäßige Fläche aus n Schollen: Jede zeigt mit der flachen Seite nach außen, so entsteht ein ausgebrochener Rand ohne Zacken
	local function fladen(weit: number, n: number, tief: number, farbe: Color3, stoff: Enum.Material?, w0: number)
		stueck(0, 0, weit * 0.8, weit * 0.8, w0, tief, farbe, stoff)
		for i = 1, n do
			local a = w0 + i * 2 * PI / n + (zu() - 0.5) * 0.5
			local gr = weit * (0.42 + zu() * 0.16)
			local ab = weit * (0.5 + (zu() - 0.5) * 0.12) - gr / 2
			stueck(math.cos(a) * ab, math.sin(a) * ab, gr, gr * (1 + zu() * 0.35), a + (zu() - 0.5) * 0.3, tief + i * 0.004, farbe:Lerp(LOCH, zu() * 0.12), stoff)
		end
	end
	local hell = w.farbe.R * 0.3 + w.farbe.G * 0.59 + w.farbe.B * 0.11
	local art = bruchart(b, w.stoff)
	local putz = art.rand or (if hell < 0.5 then PUTZHELL else PUTZDUNKEL)
	local w0 = zu() * 6.28
	-- 1: Putz ab (helle Bruchkante), darunter kommt das Mauerwerk heraus
	fladen(mass, if g >= 3 then 7 elseif g == 2 then 5 else 3, 0.01, putz, art.randStoff, w0)
	fladen(mass * 0.74, if g >= 3 then 5 elseif g == 2 then 3 else 0, 0.06, art.innen, art.innenStoff, w0 + 1)
	-- 2: ein Loch; am Rand stehen einzelne Steine vor
	if stand >= 2 then
		local loch = mass * (0.3 + stand * 0.075)
		fladen(loch, if g >= 3 then 5 elseif g == 2 then 3 else 0, 0.12, LOCH, nil, w0 + 2)
		if g >= 2 then
			for i = 1, stand + (if g >= 3 then 1 else 0) do
				local a = w0 + i * 2 * PI / (stand + 1)
				stueck(math.cos(a) * loch * 0.5, math.round(math.sin(a) * loch * 0.5 / 0.3) * 0.3, 0.62, 0.27, (zu() - 0.5) * 0.3, 0.19 + i * 0.003, art.stueck[i % 3 + 1], art.innenStoff)
			end
		end
		-- Ruß zieht nach oben: ein weicher dunkler Fleck
		local r = W.teil("Bruchruss")
		local rb, rh = math.min(mass * 1.3, w.breit), math.min(mass * 1.9, w.hoch)
		r.Transparency = 1
		r.Size = Vector3.new(rb, rh, 0.05)
		r.CFrame = lage * CFrame.new(math.clamp(w.x, -(w.breit - rb) / 2, (w.breit - rb) / 2), math.clamp(w.y + mass * 0.55, -(w.hoch - rh) / 2, (w.hoch - rh) / 2), -0.24)
		local d = Instance.new("Decal")
		d.Name = "Russ"
		d.Face = Enum.NormalId.Front
		d.Texture = W.SCHEIN
		d.Color3 = rgb(12, 10, 10)
		d.Transparency = if stand == 2 then 0.45 elseif stand == 3 then 0.25 else 0.08
		d.Parent = r
		dazu(r)
	end
	-- 3: Stahlstäbe ragen quer durch das Loch, jeder anders verbogen
	if stand >= 3 and art.stab then
		for i = 1, (if g >= 3 then 3 elseif g == 2 then 2 else 1) + (stand - 3) do
			local quer = i == 4 or i == 2 and g < 3
			local p = W.teil("Bruchstahl", nil, METALL)
			local l = mass * (0.5 + zu() * 0.16)
			p.Size = Vector3.new(0.13, l, 0.13)
			p.Color = ROST
			local x, y = (if quer then 0 else (i - 2) * mass * 0.14), (if quer then mass * 0.06 else (zu() - 0.5) * mass * 0.12)
			p.CFrame = lage * CFrame.new(w.x + x, w.y + y, -0.24) * CFrame.Angles((zu() - 0.4) * 0.2, 0, (if quer then PI / 2 else 0) + (zu() - 0.5) * 0.3)
			dazu(p)
		end
	end
	-- 4: tief drinnen glimmt es (ruhig, ohne Licht)
	if stand >= 4 then
		for i = 1, if g >= 2 then 3 else 1 do
			local a = w0 + i * 2.3
			stueck(math.cos(a) * mass * 0.14, math.sin(a) * mass * 0.12, mass * 0.09, mass * 0.07, zu() * PI, 0.17 + i * 0.003, rgb(170, 54, 18), NEON)
		end
	end
	schutt(b, lage, w.x, mass, art, putz, stand, g, zu)
end
-- Bruchstellen zur Schadensstufe: Repariert man den Bau, sind sie wieder zu
function R.risse(b: any, stand: number)
	for _, p in b.risse or {} do p:Destroy() end
	b.bruchPlan = nil
	b.risse = {}
	if stand == 0 then return end
	b.waende = b.waende or waende(b)
	b.bruchPlan = { stand = stand, i = 1 }
	-- Kleine Bauten ohne glatte Wand: Teile liegen davor, den Rest erzählen Rauch, Funken und Feuer
	if #b.waende == 0 and b.art ~= "draht" and b.art ~= "minen" then
		local k = 500 + math.floor(b.saat * 1000)
		schutt(b, b.ort * CFrame.new(0, 0, -b.breit * 0.4), 0, b.breit * 0.8, BLECH, BLECH.rand :: Color3, stand, b.guete, function(): number
			k = (k * 48271) % 2147483647
			return k / 2147483647
		end)
	end
end
-- Jede Wand kommt in einem eigenen Bild dran, damit nichts ruckelt
function R.bruchBild(b: any)
	local plan = b.bruchPlan
	local i, stand = plan.i, plan.stand
	if i > math.min(#b.waende, R.FLAECHEN[b.guete][stand] + (if b.art == "kern" then b.guete - 1 elseif b.art == "lager" then 1 else 0)) then
		b.bruchPlan = nil
		return
	end
	plan.i = i + 1
	bruch(b, b.waende[i], 1000 + math.floor(b.saat * 1000) * 7 + i * 313, stand)
end

-- ---------- Aufbau und Ausbau ----------
R.BAUSEK = 1.5 -- ein neuer Bau: Die Teile fahren von unten nach oben aus dem Boden und von innen nach außen, zuletzt klappt der Kopf hoch
R.AUSBAUSEK = 1.1
type Zug = { teil: BasePart, von: CFrame, nach: CFrame, ab: number }
local function kennung(b: any, i: number): string
	local g, p = b.fest[i].Size, b.ort:PointToObjectSpace(b.lagen[i].Position)
	return string.format("%.1f/%.1f/%.1f/%.1f/%.1f/%.1f", g.X, g.Y, g.Z, p.X, p.Y, p.Z)
end
-- Welche Teile hatte die alte Stufe? Beim Ausbau bewegen sich nur die, die dazukommen
function R.merken(b: any): { [string]: boolean }
	local l = {}
	for i in b.fest do l[kennung(b, i)] = true end
	return l
end
function R.bauStart(b: any, alt: { [string]: boolean }?)
	local zuege: { Zug } = {}
	for i, p in b.fest do
		if alt and alt[kennung(b, i)] then continue end
		local nach: CFrame = b.lagen[i]
		local o = b.ort:PointToObjectSpace(nach.Position)
		local h = math.clamp(o.Y / math.max(1, b.hoch), 0, 1)
		local von = if alt then Vector3.new(o.X * 0.5, o.Y - math.min(o.Y, 1), o.Z * 0.5) else Vector3.new(o.X * 0.45, -math.max(p.Size.X, p.Size.Y, p.Size.Z) * 0.6, o.Z * 0.45)
		if b.art == "minen" then von = o + Vector3.new(0, 4, 0) end -- Minen fallen von oben: Ein Teller, der noch im Boden steckt, wäre unfair
		local wo: Vector3 = b.ort:PointToWorldSpace(von)
		local start = CFrame.new(wo) * nach.Rotation
		table.insert(zuege, { teil = p, von = start, nach = nach, ab = h * 0.5 })
		p.CFrame = start
	end
	b.zuege, b.bauAb, b.bauSek, b.ausbau = zuege, os.clock(), if alt then R.AUSBAUSEK else R.BAUSEK, alt ~= nil
	b.hub, b.klapp = if alt then 0 else -b.hoch, CFrame.Angles(if alt then -0.7 else -1.25, 0, 0)
	local fuss = b.ort.Position
	K.dampf(fuss + Vector3.new(0, 0.6, 0), nil, if alt then 4 else 8, rgb(196, 176, 146))
	K.ton("fx_servo", if alt then 1.25 else 0.95, 0.5, fuss, 80)
end
-- Gibt „true“ zurück, wenn alles sitzt
function R.bauBild(b: any, jetzt: number): boolean
	local x = math.clamp((jetzt - b.bauAb) / b.bauSek, 0, 1)
	for _, z in b.zuege do
		local t = math.clamp((x - z.ab) / 0.5, 0, 1)
		if t <= 0 then continue end
		if t >= 1 then
			if z.teil.CFrame ~= z.nach then z.teil.CFrame = z.nach end
		else
			local e = 1 - (1 - t) ^ 3
			z.teil.CFrame = z.von:Lerp(z.nach, e)
		end
	end
	local kopf = math.clamp((x - 0.45) / 0.55, 0, 1)
	local e = 1 - (1 - kopf) ^ 2 * (1 - 1.3 * kopf) -- mit kleinem Schwung über das Ziel hinaus
	b.hub = if b.ausbau then 0 else -b.hoch * (1 - math.min(1, kopf * 1.5)) ^ 2
	b.klapp = CFrame.Angles((if b.ausbau then -0.7 else -1.25) * (1 - e), 0, 0)
	if x < 1 then return false end
	for _, z in b.zuege do z.teil.CFrame = z.nach end
	b.hub, b.klapp, b.zuege = 0, NULL, nil
	local oben = b.ort.Position + Vector3.new(0, b.hoch * 0.7, 0)
	K.funken(oben, nil, 8, rgb(255, 196, 90))
	K.ton("rk_klack", 1.15, 0.45, oben, 80)
	return true
end

-- ---------- Türme: Hülsen, heiße Rohre ----------
R.HUELSENWEIT = 70
local HUELSENTAKT: { [string]: number } = { mg = 0.3, tur = 0.22, schnellflak = 0.35 }
-- cf = Mündung (−Z zeigt zum Ziel). Die Hülse kommt hinten rechts aus dem Verschluss
function R.schuss(b: any, cf: CFrame, weit: number)
	b.hitze = math.min(1, (b.hitze or 0) + (if b.art == "mg" then 0.05 else 0.09))
	b.rauchtNach = true
	local takt = HUELSENTAKT[b.art]
	local jetzt = os.clock()
	if not takt or weit > R.HUELSENWEIT or jetzt < (b.huelseAb or 0) then return end
	b.huelseAb = jetzt + takt
	Effekte.huelse(cf * CFrame.new(0.5, 0.1, 2.6), cf.RightVector * (6 + math.random() * 4) + Vector3.new(0, 5 + math.random() * 3, 0) - cf.LookVector * 2, "turm")
end
-- b.rohre = { { teil, farbe } }: glühen nach langem Feuern dunkelrot auf und kühlen wieder ab
function R.hitze(b: any, dt: number)
	local h = b.hitze
	if not h or h <= 0 then return end
	h = math.max(0, h - dt * 0.22)
	b.hitze = h
	local soll = math.floor(math.clamp((h - 0.35) / 0.65, 0, 1) * 8) / 8 -- in acht Schritten: Nicht jedes Bild eine neue Farbe
	if soll ~= (b.hitzeIst or 0) then
		b.hitzeIst = soll
		for _, r in b.rohre or {} do
			r.teil.Color = r.farbe:Lerp(GLUEHT, soll * 0.75)
		end
	end
end

-- ---------- Drehende Warnlichter am Startschacht ----------
-- Vier Kuppeln außen am oberen Rand, weit über Kopfhöhe. Bei Alarm kreist in jeder ein schwacher, weicher Lichtschleier (ein einziges Band mit weichem Bild, nach
-- beiden Seiten): eine halbe Umdrehung je Sekunde, also ein sanftes Kreisen und kein Blitzen. Er blendet langsam ein und aus
R.UMLAUF = 0.55
R.SCHLEIER = 0.62 -- so durchsichtig ist er an der hellsten Stelle
function R.warnlichter(b: any)
	b.umlicht = {}
	for i = 0, 3 do
		local w = i * PI / 2 + PI / 4
		local x, q = math.cos(w) * 5, math.sin(w) * 5
		b.z.w(0.62, 0.3, x, 9.75, q, rgb(38, 40, 48), METALL)
		local glas = b.z.ball(0.56, x, 10.05, q, rgb(120, 24, 18), GLATT)
		local e: any = { glas = glas, band = nil, an = false, traeger = nil, ort = b.ort * CFrame.new(x, 10.05, q), saat = i * PI / 2 }
		if b.guete >= 2 then
			local t = W.teil("Lichtschleier")
			t.Transparency = 1
			t.CFrame = e.ort
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = Vector3.new(0, 0, -5.5), Vector3.new(0, 0, 5.5)
			a0.Parent, a1.Parent = t, t
			local s = Instance.new("Beam")
			s.Name = "Schleier"
			s.Attachment0, s.Attachment1 = a0, a1
			s.Texture = W.SCHEIN
			s.TextureMode = Enum.TextureMode.Stretch
			s.TextureLength = 1
			s.Width0, s.Width1 = 2.4, 2.4
			s.Color = ColorSequence.new(rgb(255, 78, 54))
			s.LightEmission, s.LightInfluence = 0.5, 0
			s.Transparency = NumberSequence.new(R.SCHLEIER)
			s.FaceCamera = true
			s.Segments = 1
			s.Enabled = false
			s.Parent = t
			t.Parent = b.modell
			e.band, e.traeger = s, t
		end
		table.insert(b.umlicht, e)
	end
end
function R.warnBild(b: any, jetzt: number)
	local an = b.alarmBis ~= nil and jetzt < b.alarmBis
	if an and not b.alarmAn then b.alarmAb = jetzt end
	b.alarmAn = an
	for _, e in b.umlicht do
		if an ~= e.an then
			e.an = an
			e.glas.Color = if an then rgb(255, 62, 44) else rgb(120, 24, 18)
			e.glas.Material = if an then NEON else GLATT
			if e.band then e.band.Enabled = an end
		end
		if an and e.band then
			e.traeger.CFrame = e.ort * CFrame.Angles(0, jetzt * R.UMLAUF * 2 * PI + e.saat, 0)
			local voll = math.min(1, (jetzt - b.alarmAb) / 0.4, (b.alarmBis - jetzt) / 0.6)
			if voll < 1 or not e.voll then
				e.band.Transparency = NumberSequence.new(1 - (1 - R.SCHLEIER) * math.max(0, voll))
				e.voll = voll >= 1
			end
		elseif not an then
			e.voll = false
		end
	end
end

return R
