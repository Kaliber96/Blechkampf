--!strict
-- Raketenkrieg: So sehen die beiden Basen aus – Festung mit Reaktor, Geschützturm, Raketenabwehr, Schildgenerator, Schrottpresse, der gläserne
-- Startschacht mit der nächsten Rakete darin, der Startturm und das Raketenlager.
-- Der Server stellt nur einfache Klötze hin (Ordner „Basen“ in der Karte, Attribut „Basis“). Sie bestimmen, was Kugeln aufhält, wo man anstößt und was
-- Schaden nimmt. Jeder Rechner macht diese Klötze bei sich unsichtbar und stellt hier ein ausführliches Modell hinein, das sie genau ausfüllt:
-- Was man sieht, ist fest, und wo nichts zu sehen ist, stößt man auch nirgends an.
-- Bewegt wird nur Zierde: Türme drehen sich zu ihrem Ziel, die Abwehr verfolgt anfliegende Raketen, die Presse stampft, die Luke klappt auf.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local RkAlle = require(RS.Shared.RkAlle)
local RD: any = require(RS.Shared.RaketenDaten)
local Bau = require(RS.Shared.Bau)
local Form = require(RS.Shared.Form)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Raketenbild = require(script.Parent.Raketenbild)
local Rkfinale = require(script.Parent.Rkfinale)
local Knallbild = require(script.Parent.Knallbild)
local Rkregung = require(script.Parent.Rkregung)
local Ton = require(script.Parent.Ton)
local Wappen = require(script.Parent.Wappen)
local W = Effekte.bausteine

local BB = {}
BB.bauten = {} :: { [Instance]: any } -- Klotz des Servers → sein Modell
BB.teile, BB.feldteile = 0, 0 -- so viele Teile stehen gerade: in den Basen, dazwischen (für die Prüfungen)
BB.WEIT = 260 -- weiter weg bewegt sich nichts
BB.BEBT = 0.9 -- so viele Sekunden zittern die Klappen des Schachts, wenn das Triebwerk zündet
BB.STEHT = 2 -- diese Rakete steht am Anfang im Schacht (Hammer)
BB.WEICH = 14 -- so weich bremsen Türme vor dem Ziel (je größer, desto härter)
BB.BRAENDE = { 2, 4, 5 } -- so viele beschädigte Bauten brennen in voller Stärke, die nächsten zuerst (Niedrig, Mittel, Hoch); die übrigen rauchen dünn
BB.NACHLADEN = 1.6 -- so lange nach dem Start kommt die nächste Rakete hoch

local rgb = Color3.fromRGB
local PI = math.pi
local NEON, GLATT, METALL, RIFFEL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal, Enum.Material.DiamondPlate
local STEIN, GLAS, STOFF = Enum.Material.Concrete, Enum.Material.Glass, Enum.Material.Leather
local BETON, BETON2 = rgb(166, 161, 150), rgb(118, 116, 112)
local STAHL, HELL, DUNKEL, SCHWARZ = rgb(134, 142, 156), rgb(190, 197, 208), rgb(70, 76, 90), rgb(34, 37, 46)
local GELB, KUPFER, ROT = rgb(246, 188, 38), rgb(198, 120, 64), rgb(255, 58, 44)
local WARM, EISBLAU, GLUT = rgb(255, 238, 206), rgb(120, 218, 255), rgb(255, 126, 40)
local WEISS = Color3.new(1, 1, 1)
local BEIDE = { -1, 1 }
local NULL = CFrame.new()
local STEHEND, LAENGS = CFrame.Angles(0, 0, PI / 2), CFrame.Angles(0, PI / 2, 0) -- Walzen: stehend, längs (nach vorn)
local function dreh(x: number, y: number, z: number): CFrame return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z)) end

-- ---------- Werkzeug ----------
-- Vorn ist −Z (zum Gegner), unten ist y = 0. ab: erst ab dieser Grafik-Stufe (2 = nicht auf „Niedrig“, 3 = nur auf „Hoch“)
-- r = Drehung · t = Durchsicht · g = Glanz · n = Name
type Extra = { r: CFrame?, t: number?, ab: number?, g: number?, n: string? }
-- wurzel: Die Teile hängen an einem Gelenk und bewegen sich mit; ohne wurzel stehen sie fest
local function werk(b: any, wurzel: BasePart?): any
	local z: any = { vor = NULL } -- vor: dreht alles, was danach kommt (für Seiten, die sich wiederholen)
	local function an(p: BasePart, groesse: Vector3, lage: CFrame, farbe: Color3, mat: Enum.Material?, o: Extra?): any
		local e: Extra = o or {}
		p.Name = e.n or "Basis"
		p.Size = groesse
		p.Color = farbe
		p.Material = mat or GLATT
		p.Transparency = e.t or 0
		p.Reflectance = e.g or 0
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
		-- Schatten werfen nur die großen festen Stücke; jede Schraube einzeln kostete viel und brächte nichts
		p.CastShadow = b.guete >= 3 and wurzel == nil and mat ~= NEON and (e.t or 0) < 0.1 and groesse.X * groesse.Y * groesse.Z > 1.6
		local l = z.vor * lage
		if wurzel then
			p.Anchored, p.Massless = false, true
			p.CFrame = wurzel.CFrame * l
			local v = Instance.new("Weld")
			v.Name = "Halt"
			v.Part0, v.Part1, v.C0 = wurzel, p, l
			v.Parent = p
			p.Parent = wurzel
		else
			p.Anchored = true
			p.CFrame = b.ort * l
			table.insert(b.fest, p)
			table.insert(b.lagen, p.CFrame)
			p.Parent = b.modell
		end
		if mat == NEON then table.insert(b.licht, { teil = p, farbe = farbe }) end
		b.zahl += 1
		return p
	end
	local function fehlt(o: Extra?): boolean return o ~= nil and o.ab ~= nil and b.guete < o.ab end
	-- Klotz
	function z.k(sx: number, sy: number, sz: number, x: number, y: number, q: number, farbe: Color3, mat: Enum.Material?, o: Extra?): any
		if fehlt(o) then return nil end
		return an(Instance.new("Part"), Vector3.new(sx, sy, sz), CFrame.new(x, y, q) * ((o and o.r) or NULL), farbe, mat, o)
	end
	-- Walzen: w stehend, q quer (links–rechts), l längs (vorn–hinten); d = Durchmesser, h = Länge
	local function walze(lage: CFrame): (number, number, number, number, number, Color3, Enum.Material?, Extra?) -> any
		return function(d: number, h: number, x: number, y: number, q: number, farbe: Color3, mat: Enum.Material?, o: Extra?): any
			if fehlt(o) then return nil end
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Cylinder
			return an(p, Vector3.new(h, d, d), CFrame.new(x, y, q) * ((o and o.r) or NULL) * lage, farbe, mat, o)
		end
	end
	z.w, z.q, z.l = walze(STEHEND), walze(NULL), walze(LAENGS)
	-- Keil: hinten hoch, vorn flach
	function z.keil(sx: number, sy: number, sz: number, x: number, y: number, q: number, farbe: Color3, mat: Enum.Material?, o: Extra?): any
		if fehlt(o) then return nil end
		return an(Instance.new("WedgePart"), Vector3.new(sx, sy, sz), CFrame.new(x, y, q) * ((o and o.r) or NULL), farbe, mat, o)
	end
	function z.ball(d: number, x: number, y: number, q: number, farbe: Color3, mat: Enum.Material?, o: Extra?): any
		if fehlt(o) then return nil end
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		return an(p, Vector3.new(d, d, d), CFrame.new(x, y, q), farbe, mat, o)
	end
	function z.kegel(d: number, h: number, x: number, y: number, q: number, farbe: Color3, mat: Enum.Material?, o: Extra?): any
		if fehlt(o) then return nil end
		local p = an(Instance.new("Part"), Vector3.new(d, h, d), CFrame.new(x, y, q) * ((o and o.r) or NULL), farbe, mat, o)
		Form.netz(p, "kegel")
		return p
	end
	-- plattgedrückte Kugel (Radarschüssel)
	function z.schale(sx: number, sy: number, sz: number, x: number, y: number, q: number, farbe: Color3, mat: Enum.Material?, o: Extra?): any
		if fehlt(o) then return nil end
		local p = an(Instance.new("Part"), Vector3.new(sx, sy, sz), CFrame.new(x, y, q) * ((o and o.r) or NULL), farbe, mat, o)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	return z
end

-- Bewegliches Stück: Alle Teile hängen an einem unsichtbaren Gelenk; bewegt wird nur das Gelenk
local function gruppe(b: any, lage: CFrame): any
	local w = Instance.new("Part")
	w.Name = "Gelenk"
	w.Size = Vector3.new(0.2, 0.2, 0.2)
	w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.CastShadow = true, false, false, false, false
	w.Transparency = 1
	w.CFrame = b.ort * lage
	w.Parent = b.modell
	local g = werk(b, w)
	g.wurzel, g.lage = w, lage
	function g.setzen(cf: CFrame)
		g.lage = cf
		w.CFrame = if b.klapp then b.ort * CFrame.new(0, b.hub, 0) * cf * b.klapp else b.ort * CFrame.new(0, b.hub, 0) * cf
	end
	table.insert(b.gruppen, g)
	return g
end

-- Unsichtbarer Träger für Teilchen und Licht
local function ort(b: any, x: number, y: number, q: number, groesse: Vector3?): Part
	local p = W.teil("Ort")
	p.Transparency = 1
	p.Size = groesse or Vector3.new(0.2, 0.2, 0.2)
	p.CFrame = b.ort * CFrame.new(x, y, q)
	p.Parent = b.modell
	return p
end
local function lampe(p: Instance, farbe: Color3, weit: number, hell: number): PointLight
	local l = Instance.new("PointLight")
	l.Name = "Licht"
	l.Color, l.Range, l.Brightness, l.Shadows = farbe, weit, hell, false
	l.Parent = p
	return l
end
-- Ring aus geraden Stücken (n Ecken, Radius r), waagerecht
local function ring(z: any, n: number, r: number, hoch: number, dick: number, y: number, farbe: Color3, mat: Enum.Material?, o: Extra?)
	local alt = z.vor
	for i = 0, n - 1 do
		z.vor = alt * CFrame.Angles(0, i * 2 * PI / n, 0)
		z.k(2 * (r + dick / 2) * math.tan(PI / n), hoch, dick, 0, y, -r, farbe, mat, o)
	end
	z.vor = alt
end
-- Warnstreifen: gelbe Leiste mit schrägen schwarzen Feldern, Vorderseite bei q
local function warnstreifen(z: any, breit: number, hoch: number, x: number, y: number, q: number, n: number)
	z.k(breit, hoch, 0.1, x, y, q, GELB, nil, { ab = 2 })
	local w = breit / n * 0.42
	for i = 1, n do -- schräg gestellt, aber nie höher als die Leiste
		z.k(w, (hoch - w * 0.407) / 0.914, 0.05, x - breit / 2 + (i - 0.5) * breit / n, y, q - 0.05, SCHWARZ, nil, { ab = 3, r = dreh(0, 0, -24) })
	end
end

-- ---------- Bewegen ----------
local function winkelWeg(von: number, nach: number): number
	return (nach - von + PI) % (2 * PI) - PI
end
-- Drehkopf: gier = links/rechts, nick = hoch/runter; dreht höchstens „tempo“ rad/s zum Ziel. Gibt Gier und Nick zurück
local function zielen(b: any, dreh0: Vector3, ziel: Vector3): (number, number)
	local v = b.ort:PointToObjectSpace(ziel) - dreh0
	return math.atan2(-v.X, -v.Z), math.atan2(v.Y, math.max(0.1, math.sqrt(v.X * v.X + v.Z * v.Z)))
end
local function nachziehen(b: any, gier: number, nick: number, tempo: number, dt: number)
	local s = tempo * dt
	local weich = math.min(1, dt * BB.WEICH) -- kurz vor dem Ziel bremst er ab, statt hart stehen zu bleiben
	b.gier += math.clamp(winkelWeg(b.gier, gier) * weich, -s, s)
	b.nick += math.clamp((nick - b.nick) * weich, -s, s)
end

-- ---------- Rauch und Feuer an Beschädigtem, Mündungsfeuer ----------
local feuerOrt = W.reihum(6, function(): Part
	local p = W.teil("Turmfeuer")
	p.Transparency = 1
	local f = W.strahler(p, "Stich", W.FEUERBALL, 0.09, 6, 12, W.zahl(1.5, 0.7), W.zahl(0, 0.2, 1), rgb(255, 214, 140), 0.9)
	f.EmissionDirection = Enum.NormalId.Front
	local r = W.strahler(p, "Pulver", W.RAUCH, 0.7, 7, 16, W.zahl(0.6, 1.9), W.zahl(0.5, 0.75, 1), rgb(190, 188, 186), 0)
	r.EmissionDirection = Enum.NormalId.Front
	r.Drag = 3
	p.Parent = W.ordner()
	return p
end, W.da)
-- Eine brennende Stelle: Rauch, Flammen, Funken – alle noch aus. gross: Maß für die Wolken
local function brandstelle(b: any, x: number, y: number, q: number, groesse: Vector3, gross: number): Part
	local p = ort(b, x, y, q, groesse)
	p.Name = "Brand"
	local r = W.strahler(p, "Qualm", W.RAUCH, 3.4, 6, 12, W.zahl(1.3 * gross, 3.6 * gross, 5.6 * gross), W.zahl(1, 0.15, 0.45, 1), rgb(40, 38, 38), 0)
	r.EmissionDirection = Enum.NormalId.Top
	r.Acceleration = Vector3.new(0.6, 2.8, 0.2)
	r.RotSpeed = NumberRange.new(-30, 30)
	local f = W.strahler(p, "Flammen", W.FEUER, 0.75, 5, 12, W.zahl(1.7 * gross, 2.6 * gross, 0.4), W.zahl(0.05, 0.3, 1), rgb(255, 176, 90), 0.9)
	f.EmissionDirection = Enum.NormalId.Top
	f.Acceleration = Vector3.new(0, 7, 0)
	local s = W.strahler(p, "Funken", W.SCHEIN, 0.8, 16, 70, W.zahl(0.28, 0.06), W.zahl(0, 0.1, 1), rgb(255, 214, 130), 1)
	W.striche(s, 2)
	s.Acceleration = Vector3.new(0, -40, 0)
	return p
end
local function brennen(p: Part, qualm: number, flammen: number, funken: number)
	local raten: { [string]: number } = { Qualm = qualm, Flammen = flammen, Funken = funken }
	for name, rate in raten do
		local e = p:FindFirstChild(name) :: ParticleEmitter
		e.Rate = rate
		e.Enabled = rate > 0
	end
end
-- Schaden sieht man von Weitem: ab zwei Dritteln Leben raucht das Dach, ab einem Drittel brennt es oben und außen an zwei Wänden
-- (drinnen im Klotz sähe man die Flammen nicht). Auf „Niedrig“ nur das Dach
-- Fair: An den Wänden steht nie Rauch, und wo er tief anfängt (niedrige Bauten), ist er auf jeder Grafik-Stufe gleich dicht
local BRANDRATE = { 0.35, 0.6, 1 }
-- Dazwischen liegen die feineren Stufen aus Rkregung.luau: Bruchstellen ab 85 %, Funken ab der Hälfte
local function schaden(b: any, leben: number)
	local stand = if leben < 0.34 then 2 elseif leben < 0.67 then 1 else 0
	local fein = Rkregung.stufe(leben)
	if fein ~= b.riss and not b.zuege then
		b.riss = fein
		Rkregung.risse(b, fein)
	end
	local anteil = b.brandAnteil or 1
	if stand == b.schaden and anteil == b.brandWar and b.tiefAnteil == b.tiefWar and (fein == 3) == (b.funkt == true) then return end
	b.schaden, b.brandWar, b.funkt, b.tiefWar = stand, anteil, fein == 3, b.tiefAnteil
	if stand == 0 then
		for _, p in b.brand or {} do brennen(p, 0, 0, 0) end
		if b.brandlicht then b.brandlicht.Enabled = false end
		return
	end
	local gross, h, dach = b.brandWeit or 1, b.breit / 2, if b.art == "kern" then b.hoch + 0.2 else b.hoch * 0.84
	if not b.brand then
		b.brand = { brandstelle(b, -h * 0.5, dach, -h * 0.5, Vector3.new(h * 0.7, 0.4, h * 0.7), gross) }
		if b.guete >= 2 then
			table.insert(b.brand, brandstelle(b, h * 0.42, b.hoch * 0.4, -h - 0.4, Vector3.new(h * 0.6, 0.4, 0.3), gross * 0.8))
			table.insert(b.brand, brandstelle(b, -h - 0.4, b.hoch * 0.26, h * 0.3, Vector3.new(0.3, 0.4, h * 0.6), gross * 0.8))
		end
		if b.art == "kern" and b.guete >= 3 then b.brandlicht = lampe(b.brand[2], GLUT, 20, 2) end
	end
	local viel = BRANDRATE[b.guete] * anteil
	for i, p in b.brand do
		if i == 1 then
			brennen(p, (if stand == 2 then 11 else 6) * (if dach < 9 then 0.4 * (b.tiefAnteil or 1) else viel), if stand == 2 then 14 * viel else 0, if stand == 2 then 7 * viel elseif fein == 3 then 4 * viel else 0)
		else
			brennen(p, 0, if stand == 2 and anteil == 1 then 13 * viel else 0, 0)
		end
	end
	if b.brandlicht then b.brandlicht.Enabled = stand == 2 and anteil == 1 end
end

-- ---------- Leuchten an und aus (EMP, schwer beschädigt) ----------
local function strom(b: any, an: boolean)
	if b.strom == an then return end
	b.strom = an
	for _, l in b.licht do
		l.teil.Material = if an then NEON else GLATT
		l.teil.Color = if an then l.farbe else l.farbe:Lerp(SCHWARZ, 0.8)
	end
	if b.leuchte then b.leuchte.Enabled = an end
	for _, s in b.strahlen or {} do s.Enabled = an end
end

-- ---------- Ausbau, Fangnetz und Notstrom am Kern ----------
-- Seil zwischen zwei Punkten (Bezug: Bauwerk). Zählt nicht zu den festen Teilen: Netz und Notlicht kommen und gehen, ohne dass der Kern neu gebaut wird
local function seil(b: any, eltern: Instance, a: Vector3, e: Vector3, dick: number, farbe: Color3, mat: Enum.Material?): Part
	local p = W.teil("Seil", nil, mat or METALL)
	p.Color = farbe
	p.Size = Vector3.new(dick, dick, (e - a).Magnitude + dick * 0.6)
	local v = (e - a).Unit
	p.CFrame = b.ort * CFrame.lookAt((a + e) / 2, e, if math.abs(v.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis)
	p.Parent = eltern
	return p
end
-- Fangnetz: Stahlseile von den Ecktürmen zu einer Spitze über dem Reaktor, dazwischen zwei Ringe mit glühenden Knoten
local function netzBauen(b: any): Model
	local m = Instance.new("Model")
	m.Name = "Fangnetz"
	local n = if b.guete >= 2 then 8 else 4
	local reihen: { { Vector3 } } = {}
	for i = 0, n - 1 do
		local w = PI / 4 + i * 2 * PI / n
		local ecke = math.abs(math.cos(w)) > 0.3 and math.abs(math.sin(w)) > 0.3
		local fuss = if ecke then Vector3.new(math.sign(math.cos(w)) * 5.4, 12, math.sign(math.sin(w)) * 5.4) else Vector3.new(math.cos(w) * 6.4, 12.1, math.sin(w) * 6.4)
		local l = {}
		for k = 0, 3 do
			local x = k / 3
			l[k + 1] = fuss:Lerp(Vector3.new(0, 18.6, 0), x) + Vector3.new(0, math.sin(x * PI) * 1.7, 0)
			if k > 0 then seil(b, m, l[k], l[k + 1], 0.16, HELL) end
		end
		reihen[i + 1] = l
	end
	for i = 1, n do
		local da, dort = reihen[i], reihen[i % n + 1]
		for k = 2, 3 do
			seil(b, m, da[k], dort[k], 0.12, HELL)
			if b.guete >= 2 then
				local p = W.teil("Knoten", Enum.PartType.Ball, NEON)
				p.Color, p.Size, p.CFrame = b.team, Vector3.new(0.42, 0.42, 0.42), b.ort * CFrame.new(da[k])
				p.Parent = m
			end
		end
	end
	m.Parent = b.modell
	return m
end
-- Notstrom: zwei orange Drehlichter auf dem Dach und ein glühendes Aggregat dazwischen
local ORANGE = rgb(255, 150, 40)
local function notstromBauen(b: any): (Model, { any })
	local m = Instance.new("Model")
	m.Name = "Notstrom"
	local lichter = {}
	for _, s in BEIDE do
		local fuss = W.teil("Notlampe", nil, METALL)
		fuss.Color, fuss.Size, fuss.CFrame = SCHWARZ, Vector3.new(0.9, 0.5, 0.9), b.ort * CFrame.new(s * 2.4, 11.35, -5.7)
		fuss.Parent = m
		local kugel = W.teil("Notlampe", Enum.PartType.Ball, NEON)
		kugel.Color, kugel.Size, kugel.CFrame = ORANGE, Vector3.new(0.9, 0.9, 0.9), b.ort * CFrame.new(s * 2.4, 12, -5.7)
		kugel.Parent = m
		local arm = W.teil("Notstrahl", nil, NEON)
		arm.Color, arm.Size, arm.Transparency = ORANGE, Vector3.new(5, 0.34, 0.34), 0.45
		arm.Parent = m
		table.insert(lichter, { teil = arm, lage = CFrame.new(s * 2.4, 12, -5.7), s = s })
	end
	local kasten = W.teil("Aggregat", nil, METALL)
	kasten.Color, kasten.Size, kasten.CFrame = DUNKEL, Vector3.new(2.6, 0.9, 1), b.ort * CFrame.new(0, 11.5, -5.7)
	kasten.Parent = m
	local glut = W.teil("Aggregat", nil, NEON)
	glut.Color, glut.Size, glut.CFrame = ORANGE, Vector3.new(2, 0.3, 0.1), b.ort * CFrame.new(0, 11.6, -6.23)
	glut.Parent = m
	if b.guete >= 3 then lampe(kasten, ORANGE, 18, 1.4) end
	m.Parent = b.modell
	return m, lichter
end
-- Stufe 2: Panzerschultern mit Dornen und Suchscheinwerfer. Stufe 3: Dornenkrone und eine glühende Naht rund um die Festung
local function kernPlus(b: any)
	local z, T = b.z, b.team
	if b.stufe >= 2 then
		for _, x in BEIDE do
			for _, q in BEIDE do
				z.k(3.9, 1.5, 0.34, x * 5.2, 9.45, q * 6.95, STAHL, METALL, { r = dreh(q * 9, 0, 0) })
				z.k(0.34, 1.5, 3.9, x * 6.95, 9.45, q * 5.2, STAHL, METALL, { r = dreh(0, 0, -x * 9) })
				z.k(3.2, 0.18, 0.1, x * 5.2, 9.3, q * 7.15, ROT, NEON, { ab = 2, r = dreh(q * 9, 0, 0) })
				z.k(0.1, 0.18, 3.2, x * 7.15, 9.3, q * 5.2, ROT, NEON, { ab = 2, r = dreh(0, 0, -x * 9) })
				for _, o in { -1.1, 0, 1.1 } do
					z.kegel(0.46, 1.5, x * 5.2 + o, 10.7, q * 6.95, HELL, METALL, { ab = if o == 0 then 2 else 3, r = dreh(q * 24, 0, 0) })
					z.kegel(0.46, 1.5, x * 6.95, 10.7, q * 5.2 + o, HELL, METALL, { ab = if o == 0 then 2 else 3, r = dreh(0, 0, -x * 24) })
				end
			end
			-- Suchscheinwerfer nach vorn
			z.w(0.22, 1.7, x * 5.2, 12.5, -5.2, SCHWARZ, METALL)
			z.k(1.3, 0.9, 1, x * 5.2, 13.5, -5.2, SCHWARZ, METALL, { r = dreh(-14, x * 10, 0) })
			z.k(1.05, 0.66, 0.1, x * 5.2 - x * 0.09, 13.36, -5.72, WEISS, NEON, { r = dreh(-14, x * 10, 0) })
		end
	end
	if b.stufe >= 3 then
		z.k(14.05, 0.26, 14.05, 0, 10.12, 0, GLUT, NEON)
		for i = 0, 11 do
			z.vor = CFrame.Angles(0, i * PI / 6, 0)
			local ab = if i % 2 == 1 then 2 else 1
			z.kegel(1.1, 3.8, 0, 13, -6.2, SCHWARZ, METALL, { ab = ab, r = dreh(-16, 0, 0) })
			z.k(0.26, 1.7, 0.16, 0, 12.1, -6.42, T, NEON, { ab = ab, r = dreh(-16, 0, 0) })
		end
		z.vor = NULL
		-- zweiter Kranz aus Klauen um den Reaktor
		for i = 0, 3 do
			z.vor = CFrame.Angles(0, i * PI / 2, 0)
			z.k(0.8, 4.6, 0.9, 0, 13.4, -4.5, STAHL, METALL, { r = dreh(-10, 0, 0) })
			z.kegel(0.8, 2, 0, 16.4, -4, ROT, METALL, { r = dreh(24, 0, 0) })
		end
		z.vor = NULL
	end
	local netz: Model?, not_: Model?, lichter: { any } = nil, nil, {}
	local alt = b.takt
	b.takt = function(dt: number, jetzt: number)
		alt(dt, jetzt)
		local k = b.klotz
		local will = k:GetAttribute("Netz") == true
		if will and not netz then
			netz = netzBauen(b)
		elseif not will and netz then
			netz:Destroy()
			netz = nil
		end
		will = k:GetAttribute("Notstrom") == true
		if will and not not_ then
			not_, lichter = notstromBauen(b)
		elseif not will and not_ then
			not_:Destroy()
			not_, lichter = nil, {}
		end
		for _, l in lichter do l.teil.CFrame = b.ort * l.lage * CFrame.Angles(0, jetzt * 3.2 * l.s, 0) end
	end
end

-- ---------- Störsender ----------
-- Klotz 4 × 13 × 4: Stahlgerüst um einen Stapel Kupferspulen, vier Antennenfelder unter dem Dach, oben dreht sich ein Hörnerpaar mit zwei Schüsseln
local function stoer(b: any)
	local z, T = b.z, b.team
	z.k(4.5, 0.5, 4.5, 0, 0.25, 0, BETON2, STEIN)
	z.k(2.9, 9.8, 2.9, 0, 5.3, 0, SCHWARZ, METALL)
	for _, x in BEIDE do
		for _, q in BEIDE do
			z.k(0.62, 10.2, 0.62, x * 1.68, 5.5, q * 1.68, STAHL, METALL)
			z.k(1, 0.9, 1, x * 1.68, 0.9, q * 1.68, DUNKEL, METALL, { ab = 2 })
			z.kegel(0.62, 1.8, x * 1.68, 11.4, q * 1.68, HELL, METALL, { ab = 2, r = dreh(q * 12, 0, -x * 12) })
		end
	end
	for i = 0, 2 do
		local y = 2.5 + i * 1.55
		z.w(3.5, 0.62, 0, y, 0, KUPFER, METALL)
		z.w(3.62, 0.18, 0, y + 0.62, 0, T, NEON, { ab = if i == 1 then 1 else 2 })
		z.w(3.3, 0.3, 0, y + 0.88, 0, DUNKEL, METALL, { ab = 3 })
	end
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		-- Antennenfeld: helle Platte mit glühenden Punkten
		z.k(2.7, 2.5, 0.22, 0, 8.55, -1.84, rgb(222, 228, 238), nil, { r = dreh(7, 0, 0) })
		z.k(2.95, 0.2, 0.34, 0, 9.9, -1.75, ROT, METALL, { ab = 2 })
		for x = -1, 1 do
			for y = -1, 1 do z.k(0.4, 0.4, 0.08, x * 0.8, 8.55 + y * 0.74, -1.96 - y * 0.09, SCHWARZ, nil, { ab = 3, r = dreh(7, 0, 0) }) end
		end
		z.k(2.2, 0.14, 0.1, 0, 7.12, -1.86, T, NEON)
		z.k(2.8, 0.34, 0.34, 0, 10.5, -1.7, DUNKEL, METALL)
		if i == 0 then warnstreifen(z, 2.4, 0.5, 0, 1.35, -1.8, 4) else z.k(2.3, 0.3, 0.3, 0, 1.4, -1.75, STAHL, METALL, { ab = 2 }) end
	end
	z.vor = NULL
	z.w(1.3, 0.5, 0, 10.9, 0, STAHL, METALL)
	-- Kopf
	local kopf = gruppe(b, CFrame.new(0, 11.9, 0))
	kopf.w(0.8, 1.2, 0, 0, 0, DUNKEL, METALL)
	kopf.k(3.6, 0.32, 0.4, 0, 0.2, 0, STAHL, METALL)
	kopf.ball(0.9, 0, 0.85, 0, ROT, NEON)
	for _, s in BEIDE do
		kopf.schale(1.5, 1.5, 0.5, s * 1.55, 0.3, -0.3, HELL, METALL, { r = dreh(10, 0, 0) })
		kopf.k(0.16, 0.16, 0.7, s * 1.55, 0.3, -0.75, SCHWARZ, METALL, { ab = 2 })
		kopf.kegel(0.42, 1.7, s * 1.75, 1.1, 0.1, HELL, METALL, { ab = 2, r = dreh(0, 0, s * 18) })
	end
	local welle: ParticleEmitter? = nil
	if b.guete >= 2 then
		local e = W.strahler(ort(b, 0, 12.4, 0), "Stoerwelle", W.WELLE, 1.7, 0.1, 0, W.zahl(1, 11), W.zahl(0.35, 0.65, 1), T, 0.8)
		e.Rate = if b.guete >= 3 then 1.2 else 0.7
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		e.EmissionDirection = Enum.NormalId.Top
		e.Enabled = true
		welle = e
	end
	if b.guete >= 3 then b.leuchte = lampe(ort(b, 0, 8.4, -2.6), T, 12, 1) end
	local wink = 0
	b.takt = function(dt: number, _jetzt: number)
		wink += dt * (if b.strom then 2.2 else 0.15)
		kopf.setzen(CFrame.new(0, 11.9, 0) * CFrame.Angles(0, wink, 0))
		if welle and welle.Enabled ~= b.strom then welle.Enabled = b.strom end
	end
end

-- ---------- 1. Kern: Festung mit Reaktor ----------
-- Der Klotz des Servers: 13,75 breit, 11 hoch, darauf die Lampe 6,9 × 3 × 6,9
local function kern(b: any)
	local z, T, TD = b.z, b.team, b.teamDunkel
	z.k(14.7, 0.5, 14.7, 0, 0.25, 0, BETON2, STEIN)
	z.k(12.8, 9.8, 12.8, 0, 5.4, 0, DUNKEL, METALL)
	z.k(13.5, 0.9, 13.5, 0, 10.45, 0, SCHWARZ, RIFFEL)
	for _, x in BEIDE do
		for _, q in BEIDE do
			-- vier Ecktürme mit Sockel, Haube, Leuchtschlitzen und Warnlampe
			z.k(3.3, 10, 3.3, x * 5.22, 5.5, q * 5.22, STAHL, METALL)
			z.k(3.7, 1.5, 3.7, x * 5.2, 0.95, q * 5.2, BETON2, STEIN, { ab = 2 })
			z.k(3.65, 0.6, 3.65, x * 5.2, 10.75, q * 5.2, TD, METALL)
			z.k(0.26, 4.6, 0.12, x * 5.2, 5.2, q * 6.88, T, NEON)
			z.k(0.12, 4.6, 0.26, x * 6.88, 5.2, q * 5.2, T, NEON)
			for _, y in { 2.4, 8.5 } do
				z.k(2.5, 1.2, 0.16, x * 5.2, y, q * 6.92, HELL, METALL, { ab = 3 })
				z.k(0.16, 1.2, 2.5, x * 6.92, y, q * 5.2, HELL, METALL, { ab = 3 })
			end
			z.w(1.1, 0.35, x * 5.2, 11.2, q * 5.2, SCHWARZ, METALL, { ab = 2 })
			local l = z.ball(0.75, x * 5.2, 11.55, q * 5.2, ROT, NEON, { ab = 2 })
			if l then table.insert(b.blinker, l) end
		end
	end
	-- vier Seiten zwischen den Türmen
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		local platte = z.k(7.2, 2, 0.5, 0, 8.75, -6.45, TD:Lerp(SCHWARZ, 0.4), METALL)
		local tier = Wappen.TEAM[b.seite + 1]
		if tier and b.guete >= 2 then Wappen.spaeter(platte, Enum.NormalId.Front, tier.motiv, tier.farben, 1, { gross = 1.16, weit = 130 }) end
		z.k(7.1, 0.24, 0.2, 0, 7.55, -6.5, T, NEON)
		warnstreifen(z, 7.1, 0.75, 0, 1.05, -6.55, 6)
		-- Geländer oben
		z.k(7.2, 0.14, 0.14, 0, 12.1, -6.4, GELB, METALL, { ab = 3 })
		for k = -1, 1 do z.k(0.14, 1.2, 0.14, k * 3.2, 11.5, -6.4, GELB, METALL, { ab = 3 }) end
		if i == 0 then
			-- vorn: Panzertor mit Schloss
			z.k(6.3, 5.7, 0.3, 0, 4.3, -6.4, SCHWARZ, METALL)
			for _, s in BEIDE do
				z.k(2.75, 5.2, 0.36, s * 1.42, 4.15, -6.58, STAHL, RIFFEL)
				z.k(0.2, 5.2, 0.06, s * 0.15, 4.15, -6.79, GELB, nil, { ab = 2 })
				for k = 0, 2 do z.k(2.2, 0.26, 0.12, s * 1.6, 2.5 + k * 1.65, -6.8, DUNKEL, METALL, { ab = 3 }) end
				z.k(1.1, 0.24, 0.3, s * 2, 7.15, -6.7, WARM, NEON, { ab = 2 })
			end
			z.l(1.9, 0.3, 0, 4.2, -6.82, SCHWARZ, METALL, { ab = 2 })
			z.l(1.2, 0.36, 0, 4.2, -6.86, T, NEON, { ab = 2 })
			z.l(0.6, 0.42, 0, 4.2, -6.9, HELL, METALL, { ab = 3 })
		elseif i == 2 then
			-- hinten: Leitungen zum Startschacht
			for k = -1, 1 do
				z.w(1, 5.9, k * 1.9, 4.4, -6.5, if k == 0 then KUPFER else HELL, METALL, { ab = 2 })
				for _, y in { 2.4, 6.2 } do z.k(1.3, 0.4, 0.8, k * 1.9, y, -6.5, SCHWARZ, METALL, { ab = 3 }) end
			end
		else
			-- links und rechts: zwei glühende Turbinen mit drehenden Schaufeln
			for _, s in BEIDE do
				z.l(3.1, 0.4, s * 1.75, 4.4, -6.5, SCHWARZ, METALL)
				z.l(2.6, 0.44, s * 1.75, 4.4, -6.52, GLUT, NEON, { ab = 2 })
				if b.guete >= 2 then
					local g = gruppe(b, z.vor * CFrame.new(s * 1.75, 4.4, -6.78))
					for k = 0, if b.guete >= 3 then 2 else 1 do g.k(2.7, 0.62, 0.1, 0, 0, 0, SCHWARZ, METALL, { r = CFrame.Angles(0, 0, k * PI / 3) * CFrame.Angles(0.5, 0, 0) }) end
					g.l(0.7, 0.3, 0, 0, 0, HELL, METALL)
					table.insert(b.turbinen, { g = g, lage = g.lage, s = s })
				end
			end
		end
	end
	z.vor = NULL
	-- Deck mit Reaktor: Becken, vier Klauen, Glaskugel mit glühendem Herz und zwei kreisenden Ringen
	z.k(12.6, 0.24, 12.6, 0, 10.98, 0, DUNKEL, RIFFEL)
	z.w(7.6, 0.5, 0, 11.3, 0, SCHWARZ, METALL)
	z.w(6.2, 0.3, 0, 11.5, 0, T, NEON)
	z.w(4.4, 0.36, 0, 11.6, 0, SCHWARZ, METALL, { ab = 2 })
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, PI / 4 + i * PI / 2, 0)
		z.k(1, 3.4, 1.2, 0, 12.6, -3.75, STAHL, METALL, { r = dreh(-16, 0, 0) })
		z.k(0.5, 1.1, 0.7, 0, 14.2, -3.1, T, NEON, { ab = 2, r = dreh(-30, 0, 0) })
	end
	z.vor = NULL
	b.herz = z.ball(3.4, 0, 13.3, 0, T:Lerp(WEISS, 0.25), NEON)
	z.ball(4.5, 0, 13.3, 0, T:Lerp(WEISS, 0.6), GLAS, { ab = 2, t = 0.62, g = 0.15 })
	if b.guete >= 2 then
		for i = 1, 2 do
			local g = gruppe(b, CFrame.new(0, 13.3, 0))
			ring(g, 8, 2.75 + i * 0.3, 0.3, 0.26, 0, if i == 1 then HELL else SCHWARZ, METALL)
			table.insert(b.ringe, g)
		end
	end
	local o = ort(b, 0, 13.3, 0)
	if b.guete >= 3 then b.leuchte = lampe(o, T, 22, 1) end
	if b.guete >= 2 then
		-- Lichtsäule zum Himmel: So findet man die Basen von überall. Das Leuchtbild ist in der Mitte am hellsten, darum reicht die Säule auch nach unten
		local s = Instance.new("Beam")
		s.Name = "Himmelslicht"
		for i, y in { -70, 82 } do
			local a = Instance.new("Attachment")
			a.Position = Vector3.new(0, y, 0)
			a.Parent = o
			if i == 1 then s.Attachment0 = a else s.Attachment1 = a end
		end
		s.FaceCamera = true
		s.Width0, s.Width1 = 7, 7
		s.Texture = W.SCHEIN
		s.TextureMode = Enum.TextureMode.Stretch
		s.TextureSpeed = 0
		s.LightEmission, s.LightInfluence = 1, 0
		s.Color = ColorSequence.new(T :: Color3)
		s.Transparency = NumberSequence.new(0.35)
		s.Parent = o
		b.strahlen = { s }
	end
	b.takt = function(dt: number, jetzt: number)
		for i, g in b.ringe do
			local w = jetzt * (if i == 1 then 0.9 else -0.65)
			g.setzen(CFrame.new(0, 13.3, 0) * CFrame.Angles(0, w * 0.4, 0) * CFrame.Angles(PI / 2 * i + w, 0, 0.5 * i))
		end
		for _, x in b.turbinen do x.g.setzen(x.lage * CFrame.Angles(0, 0, jetzt * 5 * x.s * (if b.strom then 1 else 0.1))) end
		local puls = 3.4 + math.sin(jetzt * 3) * 0.16
		b.herz.Size = Vector3.new(puls, puls, puls)
	end
	kernPlus(b)
end

-- Boden rund um den Kern: Betonplatten, die alle sechs Bauplätze und den Schacht verbinden, Fahrspuren, das Tier des Teams vor dem Tor, Bauplätze mit
-- Montageluke (daraus fahren die Bauwerke hoch).
-- Er gehört zum Startschacht, nicht zum Kern: Fällt der Kern, bleibt der Boden liegen
local function platz(b: any, team: number, richtung: number, mitte: Vector3, stellung: boolean)
	local z, T = b.z, b.team
	local klein = RkAlle.ORTE[team + 1] -- „Alle gegen alle“: eine kleine Stellung mit vier Bauplätzen
	local B = RD.BASEN[team + 1]
	-- heim: Mitte des Kerns, gerade zur Karte; die Basis selbst schaut schräg zur Mitte des Feldes
	local heim = b.ort:Inverse() * CFrame.new(mitte.X, 0, mitte.Z)
	z.vor = heim * CFrame.Angles(0, -richtung - PI / 2, 0) -- vorn (−Z) zeigt jetzt in Blickrichtung der Basis
	if stellung then
		local G = RkAlle.BODEN
		local tief, quer = G.hinten + G.vorn, G.quer * 2
		z.k(16, 0.1, tief, 0, 0.05, (G.hinten - G.vorn) / 2, BETON, STEIN)
		z.k(quer, 0.08, 26, 0, 0.04, -4, BETON:Lerp(BETON2, 0.18), STEIN)
		for _, s in BEIDE do
			z.k(0.3, 0.04, tief, s * 7.7, 0.11, (G.hinten - G.vorn) / 2, T, nil, { ab = 2 })
			z.k(0.3, 0.04, 26, s * (G.quer - 0.3), 0.09, -4, T, nil, { ab = 2 })
			z.k(0.5, 0.06, 4.4, s * 1.4, 0.12, 9.6, SCHWARZ, METALL, { ab = 2 })
		end
	else
		z.k(22, 0.1, 50, 0, 0.05, 0, BETON, STEIN)
		z.k(50, 0.08, 24.5, 0, 0.04, -4.3, BETON:Lerp(BETON2, 0.18), STEIN)
		for _, s in BEIDE do
			z.k(0.3, 0.04, 50, s * 10.7, 0.11, 0, GELB, nil, { ab = 2 })
			z.k(0.3, 0.04, 24.5, s * 24.7, 0.09, -4.3, GELB, nil, { ab = 2 })
			-- Leitungskanal vom Kern zum Schacht
			z.k(0.5, 0.06, 6.4, s * 1.4, 0.12, 10.6, SCHWARZ, METALL, { ab = 2 })
		end
		for k = -2, 2 do z.k(21.4, 0.03, 0.12, 0, 0.105, k * 9.6, BETON2, STEIN, { ab = 3 }) end
	end
	local tier = if stellung then nil else Wappen.TEAM[team + 1]
	if tier and b.guete >= 2 then
		local m, breit = Wappen.finde(tier.motiv), 14
		local hier = b.ort * z.vor
		Wappen.spaeter(Wappen.boden((hier * CFrame.new(0, 0.125, -12)).Position, breit, breit * m.h / m.b, hier.LookVector, b.modell), Enum.NormalId.Top, tier.motiv, tier.farben, b.guete, { weit = 190 })
	end
	z.vor = heim
	local orte: { { number } } = {}
	if stellung then
		for _, p in klein.slots do table.insert(orte, { p.X - klein.pos.X, p.Z - klein.pos.Z }) end
	else
		for _, q in B.slots do table.insert(orte, { (q[1] - B.x) / D.MASS, (q[2] - B.y) / D.MASS }) end
	end
	for _, o in orte do
		local x, y = o[1], o[2]
		z.k(5.9, 0.16, 5.9, x, 0.08, y, DUNKEL, RIFFEL)
		z.w(3.7, 0.05, x, 0.18, y, T, NEON, { n = "Bauplatz" })
		z.w(3.2, 0.07, x, 0.19, y, SCHWARZ, METALL, { n = "Bauplatz" })
		for k = 0, 2 do z.k(3.1, 0.02, 0.1, x, 0.235, y, HELL, METALL, { ab = 2, r = dreh(0, k * 60, 0) }) end
		for _, s in BEIDE do
			for _, r in BEIDE do
				z.k(1.5, 0.05, 0.3, x + s * 2, 0.18, y + r * 2.6, GELB, nil, { ab = 2 })
				z.k(0.3, 0.05, 1.5, x + s * 2.6, 0.18, y + r * 2, GELB, nil, { ab = 2 })
			end
		end
	end
	z.vor = NULL
end

-- ---------- 2. Geschützturm ----------
-- Klotz 4,75 × 9,4. Stufe 1/2/3 = zwei, drei, vier Rohre
local ROHRE: { { { number } } } = { { { -0.55, 0 }, { 0.55, 0 } }, { { -0.7, -0.15 }, { 0.7, -0.15 }, { 0, 0.4 } }, { { -0.55, 0.34 }, { 0.55, 0.34 }, { -0.55, -0.34 }, { 0.55, -0.34 } } }
local TURM_KOPF, TURM_ROHR = Vector3.new(0, 6.15, 0), Vector3.new(0, 1.2, -1.15)
local function turm(b: any)
	local z, T, TD = b.z, b.team, b.teamDunkel
	z.k(5.3, 0.4, 5.3, 0, 0.2, 0, BETON2, STEIN)
	z.k(4.7, 2.6, 4.7, 0, 1.6, 0, STAHL, METALL)
	z.k(3.9, 2.6, 3.9, 0, 4.1, 0, DUNKEL, METALL)
	z.k(4.85, 0.5, 4.85, 0, 5.65, 0, SCHWARZ, RIFFEL)
	z.k(4.92, 0.2, 4.92, 0, 5.28, 0, T, NEON)
	z.w(3.4, 0.4, 0, 6.05, 0, HELL, METALL)
	for _, x in BEIDE do
		for _, q in BEIDE do
			z.k(0.9, 2.7, 0.9, x * 1.9, 4.1, q * 1.9, STAHL, METALL)
			z.k(0.5, 0.5, 0.5, x * 2.15, 3.05, q * 2.15, HELL, METALL, { ab = 3 })
		end
	end
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		z.k(2.5, 1.9, 0.3, 0, 4.1, -2.05, TD, METALL, { ab = 2 })
		z.k(1.7, 0.2, 0.08, 0, 4.5, -2.22, WEISS, nil, { ab = 3 })
		z.k(1.7, 0.2, 0.08, 0, 4, -2.22, WEISS, nil, { ab = 3 })
		warnstreifen(z, 4.6, 0.5, 0, 0.75, -2.38, 5)
		if i == 0 then
			z.k(1.7, 1.7, 0.16, 0, 1.95, -2.4, DUNKEL, METALL, { ab = 2 })
			z.k(0.9, 0.22, 0.1, 0, 2.4, -2.5, WARM, NEON, { ab = 2 })
			z.w(0.2, 0.7, 0.55, 1.7, -2.52, HELL, METALL, { ab = 3 })
		elseif i == 2 then
			-- Munitionskasten mit Gurt nach oben
			z.k(2, 1.4, 0.6, 0, 2.1, -2.5, GELB:Lerp(SCHWARZ, 0.55), METALL, { ab = 2 })
			for k = 0, 3 do z.k(0.9, 0.62, 0.24, 0, 3.05 + k * 0.7, -2.5 + k * 0.05, KUPFER, METALL, { ab = 3 }) end
		elseif i == 1 then
			for _, s in BEIDE do z.k(0.12, 4.8, 0.12, s * 0.45, 2.9, -2.52, GELB, METALL, { ab = 3 }) end
			for k = 0, 5 do z.k(0.9, 0.1, 0.1, 0, 0.8 + k * 0.82, -2.52, GELB, METALL, { ab = 3 }) end
		else
			for k = 0, 2 do z.k(2.4, 0.16, 0.2, 0, 1.5 + k * 0.42, -2.42, SCHWARZ, METALL, { ab = 3, r = dreh(30, 0, 0) }) end
		end
	end
	z.vor = NULL
	-- Kopf
	local k = gruppe(b, CFrame.new(TURM_KOPF))
	k.k(3.2, 0.4, 3.4, 0, 0.3, 0.1, SCHWARZ, METALL)
	k.k(3, 1.5, 2.5, 0, 1.2, 0.5, STAHL, METALL)
	k.keil(3, 1.5, 1, 0, 1.2, -1.25, STAHL, METALL)
	for _, s in BEIDE do
		k.k(0.42, 1.8, 3, s * 1.68, 1.2, 0.15, TD, METALL)
		k.k(0.1, 0.24, 2.2, s * 1.92, 1.35, 0.1, T, NEON, { ab = 2 })
	end
	k.k(2.5, 0.3, 2.3, 0, 2.05, 0.55, DUNKEL, METALL)
	k.w(1.2, 0.24, 0.5, 2.28, 0.8, HELL, METALL, { ab = 3 })
	k.q(1.7, 2.2, 0, 1.15, 2, KUPFER:Lerp(SCHWARZ, 0.3), METALL, { ab = 2 })
	for _, s in BEIDE do k.q(1.85, 0.2, s * 0.8, 1.15, 2, SCHWARZ, METALL, { ab = 3 }) end
	k.k(1.3, 0.4, 0.5, 0, 2.3, -0.5, SCHWARZ, METALL, { ab = 2 })
	k.k(1, 0.24, 0.1, 0, 2.32, -0.77, ROT, NEON, { ab = 2 })
	k.w(0.1, 2, -1.2, 3, 1.4, SCHWARZ, METALL, { ab = 3 })
	k.ball(0.26, -1.2, 4, 1.4, ROT, NEON, { ab = 3 })
	-- Rohre
	local r = gruppe(b, CFrame.new(TURM_KOPF + TURM_ROHR))
	r.k(2.3, 1.3, 0.8, 0, 0, -0.1, SCHWARZ, METALL)
	local l = ROHRE[math.clamp(b.stufe, 1, 3)]
	b.rohre = {}
	for _, p in l do
		table.insert(b.rohre, { teil = r.l(0.42, 3.4, p[1], p[2], -2, DUNKEL, METALL), farbe = DUNKEL })
		r.l(0.64, 1.5, p[1], p[2], -1.05, STAHL, METALL, { ab = 2 })
		r.l(0.68, 0.55, p[1], p[2], -3.55, SCHWARZ, METALL)
		r.l(0.72, 0.12, p[1], p[2], -3.2, T, NEON, { ab = 3 })
	end
	b.gier, b.nick, b.stoss, b.lauf = 0, 0, 0, 1
	local ruhe = b.saat * 6.28
	-- Wo ist die Mündung, wenn der Turm auf „ziel“ zeigt? Dort beginnt die Leuchtspur
	b.muendung = function(ziel: Vector3): (Vector3, CFrame)
		local gier, nick = zielen(b, TURM_KOPF + TURM_ROHR, ziel)
		b.lauf = b.lauf % #l + 1
		local p = l[b.lauf]
		local cf = b.ort * CFrame.new(TURM_KOPF) * CFrame.Angles(0, gier, 0) * CFrame.new(TURM_ROHR) * CFrame.Angles(nick, 0, 0) * CFrame.new(p[1], p[2], -3.9)
		return cf.Position, cf
	end
	b.takt = function(dt: number, jetzt: number)
		if b.ziel and jetzt < b.zielBis then
			local gier, nick = zielen(b, TURM_KOPF + TURM_ROHR, b.ziel)
			nachziehen(b, gier, nick, 11, dt)
		elseif b.strom then
			nachziehen(b, math.sin(jetzt * 0.45 + ruhe) * 1.1, 0.05 + math.sin(jetzt * 0.8 + ruhe) * 0.06, 0.8, dt)
		end
		b.stoss = math.max(0, b.stoss - dt * 7)
		local kopf = CFrame.new(TURM_KOPF) * CFrame.Angles(0, b.gier, 0)
		k.setzen(kopf)
		r.setzen(kopf * CFrame.new(TURM_ROHR) * CFrame.Angles(b.nick, 0, 0) * CFrame.new(0, 0, b.stoss * 0.45))
	end
end

-- ---------- 3. Raketenabwehr ----------
-- Klotz 5,25 × 10,6. Werfer mit vier, sechs, acht Rohren, daneben eine drehende Radarschüssel
local WERFER_KOPF, WERFER_ACHSE = Vector3.new(0, 5.5, 0), Vector3.new(0, 2.3, 0)
local function abwehr(b: any)
	local z, T, TD = b.z, b.team, b.teamDunkel
	z.k(5.8, 0.4, 5.8, 0, 0.2, 0, BETON2, STEIN)
	z.k(5.2, 1.9, 5.2, 0, 1.3, 0, TD, METALL)
	z.k(4.2, 2.8, 4.2, 0, 3.6, 0, DUNKEL, METALL)
	z.k(5.3, 0.5, 5.3, 0, 5.05, 0, SCHWARZ, RIFFEL)
	z.k(5.36, 0.2, 5.36, 0, 4.7, 0, T, NEON)
	z.w(3.8, 0.4, 0, 5.45, 0, HELL, METALL)
	for _, x in BEIDE do
		for _, q in BEIDE do
			-- Stützen mit Hydraulik
			z.k(0.8, 2.9, 0.8, x * 2.2, 3.6, q * 2.2, STAHL, METALL)
			z.w(0.42, 2.2, x * 2.2, 3.4, q * 2.66, HELL, METALL, { ab = 3 })
			z.k(1.3, 0.35, 1.3, x * 2.25, 0.5, q * 2.25, SCHWARZ, METALL, { ab = 2 })
		end
	end
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		warnstreifen(z, 5, 0.5, 0, 2.05, -2.62, 5)
		if i % 2 == 0 then
			-- Schaltschrank mit Leuchtpunkten
			z.k(2.7, 1.9, 0.5, 0, 3.6, -2.2, STAHL, METALL, { ab = 2 })
			z.k(1.5, 0.7, 0.1, -0.4, 3.95, -2.48, EISBLAU, NEON, { ab = 2 })
			for n = 0, 2 do z.k(0.24, 0.24, 0.1, 0.9, 4.2 - n * 0.4, -2.48, ({ ROT, GELB, rgb(90, 230, 120) })[n + 1], NEON, { ab = 3 }) end
			for n = 0, 3 do z.k(1.9, 0.12, 0.14, 0, 2.95 + n * 0.2, -2.5, SCHWARZ, METALL, { ab = 3 }) end
		else
			z.l(1.7, 0.5, 0, 3.6, -2.2, SCHWARZ, METALL, { ab = 2 })
			z.l(1.3, 0.54, 0, 3.6, -2.22, T, NEON, { ab = 2 })
			for n = 0, 2 do z.k(1.6, 0.16, 0.1, 0, 3.6, -2.5, SCHWARZ, METALL, { ab = 3, r = dreh(0, 0, n * 60) }) end
		end
	end
	z.vor = NULL
	local k = gruppe(b, CFrame.new(WERFER_KOPF))
	k.k(4.8, 0.5, 2.8, 0, 0.35, 0.2, DUNKEL, METALL)
	for _, s in BEIDE do
		k.k(0.55, 2.9, 1.6, s * 2.15, 1.7, 0, STAHL, METALL)
		k.l(0.9, 1.7, s * 2.15, 2.3, 0, SCHWARZ, METALL, { ab = 2, r = LAENGS })
		k.w(0.4, 1.8, s * 1.7, 1.4, 1.1, HELL, METALL, { ab = 3, r = dreh(-24, 0, 0) })
	end
	local r = gruppe(b, CFrame.new(WERFER_KOPF + WERFER_ACHSE))
	r.k(3.5, 2.3, 4.2, 0, 0, 0, STAHL, METALL)
	r.k(3.6, 0.5, 4.3, 0, 0, 0, TD, METALL)
	r.k(3.3, 2.1, 0.2, 0, 0, -2.1, SCHWARZ, METALL)
	r.k(3.3, 2.1, 0.3, 0, 0, 2.1, SCHWARZ, RIFFEL)
	r.k(0.5, 0.4, 3, 0, 1.3, 0, SCHWARZ, METALL, { ab = 3 })
	r.ball(0.5, 0, 1.4, -1.6, ROT, NEON, { ab = 3 })
	local spalten = if b.stufe >= 3 then 4 elseif b.stufe == 2 then 3 else 2
	b.spitzen = {}
	for y = 0, 1 do
		for x = 1, spalten do
			local px, py = (x - (spalten + 1) / 2) * (3.1 / spalten), (y - 0.5) * 1.02
			r.l(math.min(0.95, 2.9 / spalten), 0.3, px, py, -2.15, DUNKEL, METALL, { ab = 2 })
			local s = r.kegel(math.min(0.7, 2.3 / spalten), 0.9, px, py, -2.5, if (x + y) % 2 == 0 then ROT:Lerp(SCHWARZ, 0.15) else HELL, nil, { r = CFrame.Angles(-PI / 2, 0, 0) })
			if s then table.insert(b.spitzen, { teil = s, ab = 0 }) end
		end
	end
	-- Radar
	local d: any = nil
	if b.guete >= 2 then
		z.w(0.3, 3.4, 0, 7.4, 2.35, SCHWARZ, METALL)
		d = gruppe(b, CFrame.new(0, 9.4, 2.35))
		d.schale(3, 1.7, 0.55, 0, 0.2, -0.3, HELL, METALL, { r = dreh(14, 0, 0) })
		d.schale(2.5, 1.35, 0.5, 0, 0.2, -0.42, DUNKEL, METALL, { r = dreh(14, 0, 0) })
		d.k(0.14, 0.14, 1.1, 0, 0.1, -0.9, SCHWARZ, METALL, { ab = 3 })
		d.ball(0.34, 0, 0.1, -1.45, T, NEON)
	end
	b.gier, b.nick, b.stoss, b.lauf = b.saat * 6.28, 0.75, 0, 0
	b.muendung = function(ziel: Vector3): (Vector3, CFrame)
		local gier, nick = zielen(b, WERFER_KOPF + WERFER_ACHSE, ziel)
		-- Er feuert in dem Augenblick, in dem die Meldung kommt: Den Rest der Drehung macht er sofort
		b.gier, b.nick = gier, nick
		b.lauf = b.lauf % math.max(1, #b.spitzen) + 1
		local s = b.spitzen[b.lauf]
		if s then
			s.teil.Transparency = 1
			s.ab = os.clock() + 1.1
		end
		local cf = b.ort * CFrame.new(WERFER_KOPF) * CFrame.Angles(0, gier, 0) * CFrame.new(WERFER_ACHSE) * CFrame.Angles(nick, 0, 0) * CFrame.new(0, 0, -2.8)
		return cf.Position, cf
	end
	b.takt = function(dt: number, jetzt: number)
		if b.strom then
			-- Sie folgt der nächsten Rakete, die auf die eigene Basis zufliegt
			local nah, wer = math.huge, nil
			for _, x in Raketenbild.raketen do
				if x.nach == b.seite and x.teil then
					local w = (x.teil.Position - b.ort.Position).Magnitude
					if w < nah then nah, wer = w, x.teil.Position end
				end
			end
			if wer then
				local gier, nick = zielen(b, WERFER_KOPF + WERFER_ACHSE, wer)
				nachziehen(b, gier, math.clamp(nick, -0.1, 1.35), 3.2, dt)
			else
				nachziehen(b, b.gier + 0.2, 0.75, 0.22, dt)
			end
			if d then d.setzen(CFrame.new(0, 9.4, 2.35) * CFrame.Angles(0, jetzt * 2.2, 0)) end
		end
		b.stoss = math.max(0, b.stoss - dt * 5)
		for _, s in b.spitzen do
			if s.ab > 0 and jetzt >= s.ab then
				s.ab = 0
				s.teil.Transparency = 0
			end
		end
		local kopf = CFrame.new(WERFER_KOPF) * CFrame.Angles(0, b.gier, 0)
		k.setzen(kopf)
		r.setzen(kopf * CFrame.new(WERFER_ACHSE) * CFrame.Angles(b.nick, 0, 0) * CFrame.new(0, 0, b.stoss * 0.5))
	end
end

-- ---------- 4. Schildgenerator ----------
-- Klotz 4,4 × 10. Drei Spulen, vier Klauen, darüber schwebt eine Energiekugel; Blitze springen von den Klauen über
local function schildwerk(b: any)
	local z, T, TD = b.z, b.team, b.teamDunkel
	z.k(5, 0.4, 5, 0, 0.2, 0, BETON2, STEIN)
	z.k(4.3, 2.3, 4.3, 0, 1.5, 0, STAHL, METALL)
	z.k(4.45, 0.2, 4.45, 0, 2.5, 0, T, NEON) -- endet unter der Oberkante des Klotzes (2,65): Gleich hoch flackerten Stahl und Leuchtfarbe
	z.w(2.5, 3, 0, 4.1, 0, DUNKEL, METALL)
	for i = 0, if b.stufe >= 3 then 3 elseif b.stufe == 2 then 2 else 1 do
		z.w(3.3, 0.34, 0, 3.15 + i * 0.68, 0, KUPFER, METALL)
		z.w(2.8, 0.18, 0, 3.49 + i * 0.68, 0, EISBLAU, NEON, { ab = 2 })
	end
	z.kegel(2.2, 0.9, 0, 5.95, 0, HELL, METALL)
	b.zacken = {}
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, PI / 4 + i * PI / 2, 0)
		z.k(0.8, 4.4, 0.8, 0, 4.5, -2.6, STAHL, METALL, { r = CFrame.Angles(0, PI / 4, 0) })
		z.k(0.62, 2.6, 0.7, 0, 7.7, -2.12, TD, METALL, { r = dreh(-22, 0, 0) })
		z.k(0.3, 0.7, 0.4, 0, 9.1, -1.55, EISBLAU, NEON, { r = dreh(-22, 0, 0) })
		z.k(1, 0.5, 1, 0, 2.75, -2.6, SCHWARZ, METALL, { ab = 2, r = CFrame.Angles(0, PI / 4, 0) })
		z.k(0.24, 2.6, 0.1, 0, 4.6, -3.1, EISBLAU, NEON, { ab = 3 })
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		z.k(2.6, 1.5, 0.16, 0, 1.5, -2.2, TD, METALL, { ab = 2 })
		z.k(2.9, 4, 0.1, 0, 4.66, -2.12, rgb(206, 232, 244), GLAS, { t = 0.8, g = 0.08, n = "Scheibe" }) -- Panzerglas zwischen den Klauen: Hier ist der Klotz fest
		z.l(1, 0.24, 0, 1.5, -2.25, SCHWARZ, METALL, { ab = 3 })
		z.l(0.6, 0.3, 0, 1.5, -2.27, EISBLAU, NEON, { ab = 3 })
		warnstreifen(z, 4.2, 0.36, 0, 0.6, -2.18, 5)
	end
	z.vor = NULL
	local mitte = Vector3.new(0, 7.7, 0)
	b.kugel = z.ball(1.7, 0, mitte.Y, 0, EISBLAU:Lerp(WEISS, 0.35), NEON)
	z.ball(2.5, 0, mitte.Y, 0, EISBLAU, GLAS, { ab = 2, t = 0.6, g = 0.2 })
	if b.guete >= 2 then
		local g = gruppe(b, CFrame.new(mitte))
		ring(g, 8, 1.6, 0.2, 0.2, 0, HELL, METALL)
		table.insert(b.ringe, g)
	end
	local o = ort(b, 0, mitte.Y, 0)
	if b.guete >= 3 then b.leuchte = lampe(o, EISBLAU, 14, 1.4) end
	b.strahlen = {}
	if b.guete >= 2 then
		local heim = Instance.new("Attachment")
		heim.Parent = o
		for i = 0, 3 do
			local a = Instance.new("Attachment")
			a.CFrame = CFrame.Angles(0, PI / 4 + i * PI / 2, 0) * CFrame.new(0, 1.5, -1.5)
			a.Parent = o
			local s = Instance.new("Beam")
			s.Name = "Blitz"
			s.Attachment0, s.Attachment1 = a, heim
			s.FaceCamera = true
			s.Width0, s.Width1 = 0.16, 0.34
			s.Segments = 8
			s.LightEmission, s.LightInfluence = 1, 0
			s.Color = ColorSequence.new(rgb(220, 246, 255), EISBLAU)
			s.Transparency = NumberSequence.new(0.1)
			s.Parent = o
			table.insert(b.strahlen, s)
			table.insert(b.zacken, s)
		end
	end
	b.takt = function(dt: number, jetzt: number)
		for _, g in b.ringe do g.setzen(CFrame.new(mitte) * CFrame.Angles(jetzt * 1.3, jetzt * 0.7, 0)) end
		local d = 1.7 + math.sin(jetzt * 5) * 0.14
		b.kugel.Size = Vector3.new(d, d, d)
		if jetzt >= (b.zackAb or 0) then
			b.zackAb = jetzt + 0.07
			for _, s in b.zacken do
				s.CurveSize0, s.CurveSize1 = (math.random() - 0.5) * 3.4, (math.random() - 0.5) * 3.4
				s.Enabled = b.strom and math.random() < 0.72
			end
		end
	end
end

-- ---------- 5. Schrottpresse ----------
-- Klotz 5,25 × 8,75. Ein Stempel presst Schrott zu Würfeln; ringsum Panzerglas (darum bleiben Kugeln daran hängen)
local PRESSE_TAKT = 4.4 -- Sekunden für einen Ballen
local SCHROTT_BODEN, STEMPEL_OBEN, LOSE, FEST, AUFZUG_TIEF = 2.12, 3.18, 2, 0.94, 2.7 -- Höhen: Aufzug; Stempel oben, loser Haufen, fester Ballen (über dem Aufzug)
local function weich(x: number): number return x * x * (3 - 2 * x) end
local BUNT = { rgb(158, 78, 48), rgb(62, 108, 172), rgb(170, 176, 186), rgb(214, 162, 54), rgb(206, 212, 220), rgb(84, 142, 96), rgb(92, 98, 110), rgb(190, 116, 66), rgb(196, 68, 52) }
-- Ein Stück Schrott: Material, loser Platz { Breite, Höhe, Tiefe, x, Unterkante, z }, Drehung in Grad, dann sein Platz im Ballen auf Niedrig, Mittel, Hoch
-- (false = gibt es dort nicht). Lose liegen sie so, dass keines im anderen steckt; im Ballen füllen sie zusammen genau 2,5 × 0,94 × 2,5.
-- Mit weniger Stücken (HAUFEN: Niedrig, Mittel) sind einzelne höher: Der lose Haufen reicht überall fast bis 2 Studs, sonst presste der Stempel Luft.
local ROST = Enum.Material.CorrodedMetal
local SCHROTT: { any } = {
	{ ROST, { 1.1, 0.95, 1, -0.66, 0, -0.64 }, 7, { 1.25, 0.94, 1.25, -0.625, 0, -0.625 }, { 1.25, 0.47, 1.25, -0.625, 0, -0.625 }, { 1.25, 0.44, 1.25, -0.625, 0, -0.625 } },
	{ METALL, { 1, 0.95, 1.05, 0.68, 0, -0.62 }, -9, { 1.25, 0.94, 1.25, 0.625, 0, -0.625 }, { 1.25, 0.47, 1.25, 0.625, 0, -0.625 }, { 1.25, 0.44, 1.25, 0.625, 0, -0.625 } },
	{ RIFFEL, { 1.15, 0.75, 0.95, -0.64, 0, 0.7 }, -6, { 1.25, 0.94, 1.25, -0.625, 0, 0.625 }, { 1.25, 0.47, 1.25, -0.625, 0, 0.625 }, { 1.25, 0.44, 1.25, -0.625, 0, 0.625 } },
	{ METALL, { 0.95, 0.75, 1, 0.7, 0, 0.68 }, 11, { 1.25, 0.94, 1.25, 0.625, 0, 0.625 }, { 1.25, 0.47, 1.25, 0.625, 0, 0.625 }, { 1.25, 0.44, 1.25, 0.625, 0, 0.625 } },
	{ METALL, { 2.3, 0.14, 0.95, 0, 0.95, -0.6 }, 4, false, { 2.5, 0.47, 1.25, 0, 0.47, -0.625 }, { 2.5, 0.12, 1.25, 0, 0.44, -0.625 } }, -- Blech, quer über zwei Kisten
	{ ROST, { 1.5, 0.5, 0.8, 0.05, 0.75, 0.68 }, -8, false, { 2.5, 0.47, 1.25, 0, 0.47, 0.625 }, { 2.5, 0.3, 1.25, 0, 0.44, 0.625 } },
	{ METALL, { 0.8, 0.62, 0.7, -0.5, 1.09, -0.6 }, 22, false, false, { 1.25, 0.38, 1.25, -0.625, 0.56, -0.625 } },
	{ METALL, { 0.34, 0.88, 0.34, 0.6, 1.09, -0.62 }, 30, false, false, { 1.25, 0.38, 1.25, 0.625, 0.56, -0.625 } }, -- Rohr, das heraussteht
	{ RIFFEL, { 1.3, 0.14, 0.85, 0.3, 1.25, 0.7 }, 14, false, false, { 2.5, 0.2, 1.25, 0, 0.74, 0.625 } }, -- noch ein Blech obenauf
}
local HAUFEN: { [number]: { [number]: { number } } } = {
	{ { 1, 1.93, 0.95, -0.66, 0, -0.64 }, { 1.05, 1.3, 1.05, 0.68, 0, -0.62 }, { 1.12, 1.52, 0.95, -0.64, 0, 0.7 }, { 0.92, 1.9, 0.95, 0.7, 0, 0.68 } },
	{ [5] = { 1.7, 0.99, 0.9, 0.1, 0.95, -0.6 }, [6] = { 1.45, 0.86, 0.8, 0.05, 0.75, 0.68 } },
}
local function presse(b: any)
	local z, T, TD = b.z, b.team, b.teamDunkel
	local orange = rgb(226, 128, 40)
	z.k(5.8, 0.4, 5.8, 0, 0.2, 0, BETON2, STEIN)
	z.k(5.2, 1.7, 5.2, 0, 1.2, 0, DUNKEL, METALL)
	z.k(5.2, 1.5, 5.2, 0, 7.6, 0, orange, METALL)
	z.k(5.3, 0.24, 5.3, 0, 6.8, 0, T, NEON)
	z.k(4.4, 0.4, 4.4, 0, 8.5, 0, SCHWARZ, RIFFEL)
	for _, x in BEIDE do
		for _, q in BEIDE do
			z.k(0.7, 5, 0.7, x * 2.27, 4.5, q * 2.27, orange, METALL)
			z.k(1.05, 0.3, 1.05, x * 2.15, 2.2, q * 2.15, SCHWARZ, METALL, { ab = 3 })
			z.k(1.05, 0.3, 1.05, x * 2.15, 6.5, q * 2.15, SCHWARZ, METALL, { ab = 3 })
		end
		z.w(0.6, 1.5, x * 1.5, 9.3, 1.4, SCHWARZ, METALL, { ab = 2 })
		z.w(0.78, 0.2, x * 1.5, 10, 1.4, HELL, METALL, { ab = 3 })
		z.w(0.95, 1.7, x * 0.85, 6.2, 0, STAHL, METALL)
	end
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		z.k(3.9, 4.5, 0.1, 0, 4.35, -2.5, rgb(214, 226, 232), GLAS, { t = 0.84, g = 0.06 })
		z.k(3, 0.14, 0.2, 0, 6.62, -2.1, WARM, NEON, { ab = 2 }) -- Licht in der Kammer
		warnstreifen(z, 5.1, 0.6, 0, 1.75, -2.62, 5)
		z.k(3, 0.9, 0.1, 0, 7.6, -2.64, TD, METALL, { ab = 2 })
		-- Zahnrad: Scheibe mit Zähnen
		if i % 2 == 1 then
			for n = 0, 3 do z.k(1.5, 0.3, 0.12, 0, 7.6, -2.72, HELL, METALL, { ab = 3, r = dreh(0, 0, n * 45) }) end
			z.l(1.05, 0.2, 0, 7.6, -2.75, HELL, METALL, { ab = 3 })
			z.l(0.45, 0.26, 0, 7.6, -2.77, SCHWARZ, METALL, { ab = 3 })
		end
	end
	z.vor = NULL
	-- Schacht unter dem Stempel: Ein Aufzug bringt losen Schrott hoch und fährt den fertigen Ballen wieder hinunter
	z.k(3.1, 0.02, 3.1, 0, 2.06, 0, rgb(12, 13, 17))
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		z.k(3.42, 0.08, 0.16, 0, 2.07, -1.63, GELB, nil, { ab = 2 })
	end
	z.vor = NULL
	local aufzug = z.k(2.96, 0.12, 2.96, 0, SCHROTT_BODEN - 0.06, 0, STAHL, RIFFEL, { n = "Aufzug" })
	b.schrott = {}
	for i, x in SCHROTT do
		local fest = x[3 + math.clamp(b.guete, 1, 3)]
		if fest then
			local p = z.k(1, 1, 1, 0, 3, 0, STAHL, x[1], { n = "Schrott" })
			local haufen = HAUFEN[b.guete]
			table.insert(b.schrott, { teil = p, lose = haufen and haufen[i] or x[2], dreh = math.rad(x[3]), fest = fest })
		end
	end
	b.baender = {} -- zwei Stahlbänder halten den fertigen Ballen zusammen
	for _, s in BEIDE do
		local p = z.k(0.14, FEST + 0.03, 2.54, s * 0.7, 3, 0, SCHWARZ, METALL, { ab = 2, t = 1, n = "Spannband" })
		if p then table.insert(b.baender, { teil = p, x = s * 0.7 }) end
	end
	local g = gruppe(b, CFrame.new(0, 5.65, 0))
	b.stempel = g
	g.k(3.3, 0.7, 3.3, 0, 0, 0, SCHWARZ, METALL)
	g.k(3.34, 0.2, 3.34, 0, 0.1, 0, GELB, nil, { ab = 2 })
	g.k(2.7, 0.06, 2.7, 0, -0.34, 0, HELL, RIFFEL, { ab = 2 })
	for _, x in BEIDE do g.w(0.55, 2.6, x * 0.85, 1.6, 0, HELL, METALL, { g = 0.2 }) end
	local o = ort(b, 0, 2.7, 0, Vector3.new(2.7, 0.5, 2.7))
	if b.guete >= 2 then
		local s = W.strahler(o, "Pressfunken", W.SCHEIN, 0.5, 13, 80, W.zahl(0.22, 0.05), W.zahl(0, 0.1, 1), rgb(255, 210, 120), 1)
		W.striche(s, 2)
		s.Acceleration = Vector3.new(0, -34, 0)
		local q = W.strahler(o, "Pressdampf", W.RAUCH, 0.8, 5, 12, W.zahl(0.4, 1.3, 1.8), W.zahl(0.45, 0.7, 1), rgb(226, 226, 228), 0)
		q.Shape = Enum.ParticleEmitterShape.Cylinder
		q.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		q.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		q.EmissionDirection = Enum.NormalId.Top
		q.Drag = 4
		local d = W.strahler(ort(b, 1.5, 10.1, 1.4), "Dampf", W.RAUCH, 1.6, 5, 10, W.zahl(0.6, 1.7, 2.4), W.zahl(0.55, 0.75, 1), rgb(120, 118, 116), 0)
		d.EmissionDirection = Enum.NormalId.Top
		b.schlot = d
	end
	b.phase, b.runde, b.abschnitt = b.saat * PRESSE_TAKT, 0, 0
	b.takt = function(dt: number, jetzt: number)
		if b.strom then b.phase += dt end
		local x = b.phase % PRESSE_TAKT / PRESSE_TAKT
		-- Stempel: fällt auf den Schrott, drückt immer langsamer, hält, fährt wieder hoch. druck = 0 lose … 1 fester Ballen; hoch = Unterkante über dem Aufzug
		local druck, hoch = 0, STEMPEL_OBEN
		if x < 0.1 then
			hoch = STEMPEL_OBEN + (LOSE - STEMPEL_OBEN) * (x / 0.1) ^ 2
		elseif x < 0.36 then
			druck = 1 - (1 - (x - 0.1) / 0.26) ^ 2.2
			hoch = LOSE + (FEST - LOSE) * druck
		elseif x < 0.46 then
			druck, hoch = 1, FEST
		elseif x < 0.64 then
			druck, hoch = 1, FEST + (STEMPEL_OBEN - FEST) * weich((x - 0.46) / 0.18)
		elseif x < 0.74 then
			druck = 1
		end
		local presst = x >= 0.1 and x < 0.36
		local ruck = if presst then math.sin(jetzt * 70) * 0.018 else 0 -- der ganze Stempel zittert unter dem Druck
		g.setzen(CFrame.new(ruck, SCHROTT_BODEN + hoch + 0.37, 0))
		-- Aufzug: mit dem Ballen hinunter, mit neuem Schrott herauf
		local tief = -AUFZUG_TIEF * (if x < 0.56 then 0 elseif x < 0.7 then weich((x - 0.56) / 0.14) elseif x < 0.77 then 1 else 1 - weich(math.min(1, (x - 0.77) / 0.17)))
		aufzug.CFrame = b.ort * CFrame.new(0, SCHROTT_BODEN - 0.06 + tief + b.hub, 0)
		-- Jedes Stück wandert mit dem Druck von seinem losen Platz an seinen Platz im Ballen. Keines ragt dabei über die Unterkante des Stempels
		local heiss = if x >= 0.3 and x < 0.7 then math.clamp(math.min((x - 0.3) / 0.08, (0.7 - x) / 0.2), 0, 1) else 0
		for i, s in b.schrott do
			local l, f = s.lose, s.fest
			local function m(n: number): number return l[n] + (f[n] - l[n]) * druck end
			local h = m(2)
			s.teil.Size = Vector3.new(m(1), h, m(3))
			s.teil.CFrame = b.ort * CFrame.new(m(4) + (if presst then ruck * (i % 3 - 1) else 0), SCHROTT_BODEN + m(5) + h / 2 + tief + b.hub, m(6)) * CFrame.Angles(0, s.dreh * (1 - druck), 0)
			local farbe: Color3 = BUNT[(i + b.runde * 4) % #BUNT + 1]
			s.teil.Color = farbe:Lerp(SCHWARZ, druck * 0.22):Lerp(GLUT, heiss * 0.45)
		end
		local gebunden = x >= 0.4 and x < 0.74
		for _, s in b.baender do
			s.teil.Transparency = if gebunden then 0 else 1
			if gebunden then s.teil.CFrame = b.ort * CFrame.new(s.x, SCHROTT_BODEN + FEST / 2 + 0.01 + tief + b.hub, 0) end
		end
		-- Einmal je Abschnitt: aufsetzen (Schlag, Funken), fertig (Dampf an den Seiten), unten im Schacht (andere Farben)
		local abschnitt = if x < 0.1 then 0 elseif x < 0.36 then 1 elseif x < 0.74 then 2 else 3
		if abschnitt ~= b.abschnitt then
			b.abschnitt = abschnitt
			if abschnitt == 1 then
				Ton.ton("rk_presse", 0.92 + math.random() * 0.14, 0.5, b.ort.Position + Vector3.new(0, 3, 0), 48)
				if b.guete >= 2 then W.ausstossen(o, "Pressfunken", 9) end
			elseif abschnitt == 2 and b.guete >= 2 then
				W.ausstossen(o, "Pressfunken", 12)
				W.ausstossen(o, "Pressdampf", 12)
				W.strahlen(b.schlot, W.menge(4), 1)
			elseif abschnitt == 3 then
				b.runde += 1
			end
		end
	end
end

-- ---------- 6. Startschacht ----------
-- Klotz: Walze, 9 breit, 11 hoch. Achteckiges Glasrohr mit Leuchtröhren, oben eine Luke aus zwei Hälften, darin steht die nächste Rakete
local GLASWEIT = 4.25 -- so weit sind die Scheiben von der Mitte entfernt
local LUKE_AUF, LUKE_ZU = 0.36, 0.55 -- Sekunden
local function schacht(b: any)
	local z, T = b.z, b.team
	local R = GLASWEIT
	z.w(11.8, 0.3, 0, 0.15, 0, BETON2, STEIN)
	z.w(8.9, 0.44, 0, 0.22, 0, SCHWARZ, METALL)
	b.tisch = z.w(3.8, 0.3, 0, 0.42, 0, HELL, METALL, { n = "Hebetisch" })
	b.glut = z.w(7.2, 0.1, 0, 0.46, 0, GLUT, NEON, { t = 1, n = "Glut" })
	ring(z, 8, R, 1.1, 0.66, 0.75, STAHL, METALL)
	ring(z, 8, R, 0.9, 0.66, 10.2, STAHL, METALL)
	ring(z, 8, R + 0.36, 0.2, 0.08, 1.05, T, NEON)
	ring(z, 8, R + 0.36, 0.2, 0.08, 9.95, T, NEON, { ab = 2 })
	ring(z, 8, R + 0.34, 0.3, 0.1, 10.4, GELB, nil, { ab = 2 })
	ring(z, 8, R, 0.2, 0.34, 5.6, DUNKEL, METALL, { ab = 3 })
	for i = 0, 7 do
		z.vor = CFrame.Angles(0, i * PI / 4, 0)
		if b.guete >= 2 then z.k(3.3, 8.5, 0.14, 0, 5.5, -R, rgb(206, 232, 244), GLAS, { t = 0.82, g = 0.08, n = "Scheibe" }) end
		-- Warnfelder am Boden
		z.k(1.5, 0.06, 0.6, 0, 0.32, -5.3, if i % 2 == 0 then GELB else SCHWARZ, nil, { ab = 2 })
		z.k(0.5, 0.3, 0.12, 0, 10.4, -R - 0.42, SCHWARZ, nil, { ab = 3, r = dreh(0, 0, 24) })
		z.vor = CFrame.Angles(0, (i + 0.5) * PI / 4, 0)
		if i % 2 == 0 or b.guete >= 2 then z.k(0.42, 8.8, 0.42, 0, 5.5, -R / math.cos(PI / 8) + 0.05, HELL, METALL) end
		if i % 2 == 0 then
			z.k(0.16, 7.8, 0.16, 0, 5.5, -R / math.cos(PI / 8) + 0.42, WARM, NEON, { ab = 2 }) -- Leuchtröhre innen
			-- Abgasöffnung im Sockelring
			z.k(1, 0.5, 0.3, 0, 0.7, -4.75, SCHWARZ, METALL, { ab = 3 })
		end
	end
	z.vor = NULL
	if b.guete < 2 then z.w(8.3, 8.5, 0, 5.5, 0, rgb(206, 232, 244), GLAS, { t = 0.72 }) end
	-- Luke: zwei halbe Achtecke (Mitte, Rand und zwei schräge Ecken als Keile)
	local INNEN, LK = 4.3 * math.tan(PI / 8), 4.3 * (1 - math.tan(PI / 8))
	b.luken = {}
	for _, s in BEIDE do
		local lage = CFrame.new(s * 4.4, 10.82, 0)
		local g = gruppe(b, lage)
		g.k(INNEN, 0.34, 8.6, -s * (4.4 - INNEN / 2), 0.12, 0, STAHL, RIFFEL)
		g.k(LK, 0.34, INNEN * 2, -s * (0.1 + LK / 2), 0.12, 0, STAHL, RIFFEL)
		for _, q in BEIDE do
			-- Keil flach gelegt: Der rechte Winkel zeigt zur Mitte, die Schräge ist die Kante des Achtecks
			g.keil(0.34, LK, LK, -s * (0.1 + LK / 2), 0.12, q * (INNEN + LK / 2), STAHL, RIFFEL, { r = CFrame.fromMatrix(Vector3.zero, Vector3.new(0, -s * q, 0), Vector3.new(0, 0, q), Vector3.new(-s, 0, 0)) })
		end
		g.k(0.34, 0.08, 8.5, -s * 4.2, 0.31, 0, GELB, nil, { ab = 2 })
		for n = -3, 3 do g.k(0.36, 0.09, 0.5, -s * 4.2, 0.315, n * 1.2, SCHWARZ, nil, { ab = 3, r = dreh(0, 30, 0) }) end
		g.k(1.6, 0.16, 0.5, -s * 2.2, 0.36, -2.2, DUNKEL, METALL, { ab = 3 })
		g.k(1.6, 0.16, 0.5, -s * 2.2, 0.36, 2.2, DUNKEL, METALL, { ab = 3 })
		g.w(0.8, 0.22, -s * 2.2, 0.38, 0, ROT, NEON, { ab = 2 })
		z.l(0.6, 2.4, s * 4.55, 10.8, 0, SCHWARZ, METALL, { ab = 2 })
		table.insert(b.luken, { g = g, lage = lage, s = s })
	end
	Rkregung.warnlichter(b)
	-- Dampf aus dem Sockel, Rauch aus der offenen Luke, Nebel im Rohr
	local fuss, kopf, bauch = ort(b, 0, 0.8, 0, Vector3.new(9.4, 0.8, 9.4)), ort(b, 0, 10.6, 0, Vector3.new(6, 0.4, 6)), ort(b, 0, 4.6, 0, Vector3.new(5.6, 7, 5.6))
	if b.guete >= 2 then
		local d = W.strahler(fuss, "Dampf", W.RAUCH, 1.3, 13, 10, W.zahl(0.8, 2.8, 4), W.zahl(0.35, 0.6, 1), rgb(236, 240, 244), 0)
		d.Shape = Enum.ParticleEmitterShape.Cylinder
		d.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
		d.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
		d.EmissionDirection = Enum.NormalId.Top
		d.Drag = 3
		d.Acceleration = Vector3.new(0, 3, 0)
		local q = W.strahler(kopf, "Lukenqualm", W.RAUCH, 2.4, 17, 26, W.zahl(2.4, 5.5, 8), W.zahl(0.3, 0.5, 0.75, 1), rgb(196, 190, 184), 0)
		q.EmissionDirection = Enum.NormalId.Top
		q.Drag = 1.6
		q.Acceleration = Vector3.new(0, 4, 0)
		q.RotSpeed = NumberRange.new(-40, 40)
		local n = W.strahler(bauch, "Nebel", W.RAUCH, 0.8, 1.5, 180, W.zahl(2.4, 3.6, 4), W.zahl(0.15, 0.5, 1), rgb(232, 238, 244), 0.1)
		n.Shape = Enum.ParticleEmitterShape.Box
	end
	local licht = if b.guete >= 3 then lampe(ort(b, 0, 9, 0), WARM, 13, 1.3) else nil
	b.leuchte = licht
	-- Feuerstrahl unter der Rakete: zwei weiche Lichtbänder (außen orange, innen fast weiß) und dichtes Feuer. Nur vom Zünden bis kurz nach dem Abheben
	local duese = ort(b, 0, 4, 0, Vector3.new(0.6, 0.2, 0.6))
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = duese, duese
	b.strahl = {}
	for i, x in { { rgb(255, 132, 40), 8, 0 }, { rgb(255, 244, 206), 4, 0 } } do
		local s = Instance.new("Beam")
		s.Name = "Feuerstrahl"
		s.Attachment0, s.Attachment1 = a0, a1
		s.Texture = W.SCHEIN
		s.TextureMode = Enum.TextureMode.Stretch
		s.TextureLength = 1
		s.Width0, s.Width1 = (x[2] :: number) * 0.7, x[2] :: number
		s.Color = ColorSequence.new(x[1] :: Color3)
		s.Transparency = NumberSequence.new(x[3] :: number)
		s.LightEmission, s.LightInfluence = 0.8, 0
		s.FaceCamera = true
		s.Segments = 1
		s.ZOffset = i * 0.1
		s.Enabled = false
		s.Parent = duese
		table.insert(b.strahl, s)
	end
	local feuer = W.strahler(duese, "Duesenfeuer", W.FEUER, 0.3, 24, 9, W.zahl(1.8, 3.4, 2.4), W.zahl(0, 0.15, 1), rgb(255, 190, 96), 0.9)
	feuer.EmissionDirection = Enum.NormalId.Bottom
	local function strahl(an: boolean)
		if b.strahlAn == an then return end
		b.strahlAn, b.feuerAb = an, 0
		for _, s in b.strahl do s.Enabled = an end
	end

	-- ---- Was im Rohr steht ----
	b.schau = {}
	local boden = b.ort.Position
	local function leeren()
		for _, x in b.schau do x.teil:Destroy() end
		table.clear(b.schau)
	end
	local function stellen(hoch: number) -- 0 = noch unter dem Boden, 1 = steht auf dem Starttisch
		for _, x in b.schau do
			local p = boden + Vector3.new(0, 1 + x.halb - (1 - hoch) * x.tief + b.hub + b.schub, 0) + x.platz
			x.teil.CFrame = CFrame.lookAt(p, p + Vector3.yAxis, Vector3.xAxis)
		end
		-- Der Tisch schiebt sie hoch: Kleine Raketen stehen weiter oben, sonst verschwänden sie hinter dem Sockel
		local erste = b.schau[1]
		if erste then
			local h = math.max(0.3, 0.5 + erste.platz.Y - (1 - hoch) * erste.tief)
			local d = if #b.schau > 1 then 7.2 else 3.8
			b.tisch.Size = Vector3.new(h, d, d)
			b.tisch.CFrame = b.ort * CFrame.new(0, 0.32 + h / 2, 0) * STEHEND
		end
	end
	local function fuellen(nr: number)
		leeren()
		b.nr, b.schub, b.zuendAb = nr, 0, nil
		local Rk = RD.RAKETEN[nr]
		local a = Raketenbild.ART[Rk.id]
		for i = 0, (Rk.k or 1) - 1 do
			local w = Raketenbild.modell(nr, b.guete)
			w.Name = "Schaurakete"
			w.Parent = b.modell
			-- Der Titan ist länger als der Schacht: Er steht halb in der Grube und fährt erst durch die offene Luke hoch
			table.insert(b.schau, { i = i, teil = w, halb = a.lang / 2 - 0.6, platz = Raketenbild.platz(nr, i), tief = a.lang + 1.5 })
		end
	end
	b.auf, b.aufZiel, b.hoch0, b.hebtAb, b.hebSek, b.nachAb, b.glutBis = 0, 0, 1, nil, 1.5, nil, 0
	fuellen(BB.STEHT)
	stellen(1)
	-- „vor“: gekauft, Luke auf · „zuendung“: Triebwerk an · „los“: diese Rakete hebt ab
	b.start = function(was: string, r: any)
		local jetzt = os.clock()
		if was == "vor" then
			b.nachAb = nil
			b.aufZiel = 1
			b.alarmBis = jetzt + 3.4
			fuellen(r.nr)
			if r.art.lang > 11 then b.hoch0, b.hebtAb, b.hebSek = 0, jetzt + 0.12, 0.6 else b.hoch0, b.hebtAb = 1, nil end
			stellen(b.hoch0)
			if b.guete >= 2 then
				W.ausstossen(bauch, "Nebel", 9)
				W.ausstossen(fuss, "Dampf", 22)
				W.ausstossen(kopf, "Lukenqualm", 4)
			end
		elseif was == "zuendung" then
			b.glutBis = jetzt + 1.2
			b.zuendAb = jetzt
			b.strahlBis = nil -- von der letzten Salve
			b.bebtBis = jetzt + BB.BEBT
			strahl(true)
			if b.guete >= 2 then W.ausstossen(kopf, "Lukenqualm", 6) end
		elseif was == "los" then
			b.glutBis = math.max(b.glutBis, jetzt + 0.7)
			b.strahlBis = jetzt + 0.22
			for i, x in b.schau do
				if x.i == r.i then
					x.teil:Destroy()
					table.remove(b.schau, i)
					break
				end
			end
			if b.guete >= 2 then task.delay(0.3, function()
				if b.modell.Parent then W.ausstossen(kopf, "Lukenqualm", if r.art.klein then 3 else 11) end
			end) end
			if #b.schau == 0 then b.nachAb = jetzt + BB.NACHLADEN end
		end
	end
	local function luken(zittern: number)
		-- auf: mit Schwung und kurz darüber hinaus; zu: fällt immer schneller
		local x = b.auf
		local w = if b.aufZiel == 1 then 1 - (1 - x) ^ 2 * (1 - 1.4 * x) else x ^ 0.6
		for i, l in b.luken do
			local lage = l.lage * CFrame.Angles(0, 0, -l.s * w * 2.05)
			if zittern > 0 then
				local t = os.clock() * 74 + i * 2
				lage = CFrame.new(0, math.sin(t) * 0.13 * zittern, math.sin(t * 1.3) * 0.08 * zittern) * lage * CFrame.Angles(0, 0, math.sin(t * 0.8) * 0.05 * zittern)
			end
			l.g.setzen(lage)
		end
	end
	b.takt = function(dt: number, jetzt: number)
		Rkregung.warnBild(b, jetzt)
		-- Zündung: Der Strahl drückt die Rakete langsam hoch, die Klappen beben
		if b.zuendAb then
			b.schub = Raketenbild.hebt(Raketenbild.ART[RD.RAKETEN[b.nr].id]) * math.min(1, (jetzt - b.zuendAb) / Raketenbild.ZUENDUNG) ^ 1.3
			stellen(b.hoch0)
			if jetzt > b.zuendAb + 1.6 then b.zuendAb = nil end
		end
		if b.strahlAn then
			-- Der Strahl reicht von der Düse bis zum Boden (die Bilder sind an den Enden durchsichtig, darum steht er oben und unten über)
			local erste = b.schau[1]
			local y = if erste then erste.teil.Position.Y - boden.Y - erste.halb + 0.4 else 5
			duese.CFrame = b.ort * CFrame.new(0, y, 0)
			a0.Position, a1.Position = Vector3.new(0, 1.4, 0), Vector3.new(0, -y - 0.6, 0)
			if jetzt >= b.feuerAb then
				b.feuerAb = jetzt + 0.06
				W.ausstossen(duese, "Duesenfeuer", 5)
			end
		end
		if b.strahlAn and jetzt >= (b.strahlBis or b.glutBis) then
			b.strahlBis = nil
			strahl(false)
		end
		if b.bebtBis then
			local rest = b.bebtBis - jetzt
			if rest <= 0 then b.bebtBis = nil end
			luken(math.clamp(rest / BB.BEBT * 1.6, 0, 1))
		end
		-- Nachladen: Eine neue Rakete fährt von unten hoch, dann fällt die Luke zu
		if b.nachAb and jetzt >= b.nachAb then
			b.nachAb = nil
			local nr = b.nr
			if Raketenbild.ART[RD.RAKETEN[nr].id].lang > 11 then nr = BB.STEHT end
			fuellen(nr)
			b.hoch0, b.hebtAb, b.hebSek = 0, jetzt, 1.7
			Ton.ton("rk_lift", 1, 0.45, boden + Vector3.new(0, 3, 0), 90)
		end
		if b.hebtAb then
			local x = math.clamp((jetzt - b.hebtAb) / b.hebSek, 0, 1)
			b.hoch0 = x * x * (3 - 2 * x)
			stellen(b.hoch0)
			if x >= 1 then
				b.hebtAb = nil
				if b.hebSek > 1 then b.aufZiel = 0 end
			end
		end
		if b.auf ~= b.aufZiel then
			local vorher = b.auf
			b.auf = if b.aufZiel > b.auf then math.min(1, b.auf + dt / LUKE_AUF) else math.max(0, b.auf - dt / LUKE_ZU)
			if not b.bebtBis then luken(0) end
			if b.auf <= 0 and vorher > 0 then
				Ton.ton("rk_klack", 1, 0.55, boden + Vector3.new(0, 10, 0), 110)
				if b.guete >= 2 then W.ausstossen(fuss, "Dampf", 6) end
			end
		end
		local g = math.clamp((b.glutBis - jetzt) / 0.5, 0, 1)
		if g ~= b.glutStand then
			b.glutStand = g
			b.glut.Transparency = 1 - g
			if licht then
				licht.Color = WARM:Lerp(GLUT, g)
				licht.Brightness = 1.3 + g * 5
			end
		end
	end
end

-- ---------- 7. Startturm ----------
-- Klotz 2,2 × 15 × 2,2, vorn zeigt zum Schacht. Gittermast mit zwei Armen, Scheinwerfer, Warnlicht und wehender Fahne
local function mast(b: any)
	local z, T = b.z, b.team
	z.k(2.8, 0.4, 2.8, 0, 0.2, 0, BETON2, STEIN)
	z.k(1.3, 14, 1.3, 0, 7.2, 0, DUNKEL, METALL)
	for _, x in BEIDE do
		for _, q in BEIDE do z.k(0.34, 14.2, 0.34, x * 0.94, 7.4, q * 0.94, ROT:Lerp(SCHWARZ, 0.25), METALL) end
	end
	for i = 0, 4 do z.k(2.3, 0.24, 2.3, 0, 1.2 + i * 3.3, 0, if i % 2 == 0 then HELL else SCHWARZ, METALL, { ab = 2 }) end
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		for k = 0, 3 do z.k(0.18, 3.6, 0.12, 0, 2.85 + k * 3.3, -1, HELL, METALL, { ab = 3, r = dreh(0, 0, if (k + i) % 2 == 0 then 29 else -29) }) end
	end
	z.vor = NULL
	-- Arme und Schläuche zum Schacht
	for _, y in { 4.4, 8.6 } do
		z.k(0.9, 0.3, 1.5, 0, y, -1.75, GELB, METALL)
		z.k(0.08, 0.5, 1.5, 0.42, y + 0.4, -1.75, SCHWARZ, METALL, { ab = 3 })
		z.k(0.08, 0.5, 1.5, -0.42, y + 0.4, -1.75, SCHWARZ, METALL, { ab = 3 })
		z.l(0.3, 1.5, 0.3, y - 0.5, -1.75, KUPFER, METALL, { ab = 2 })
	end
	-- Schaltpult am Fuß
	z.k(1.5, 1.2, 0.5, 0, 1.5, -1.25, STAHL, METALL, { ab = 2 })
	z.k(1.1, 0.6, 0.08, 0, 1.75, -1.52, EISBLAU, NEON, { ab = 2 })
	for k = -1, 1 do z.k(0.22, 0.16, 0.08, k * 0.36, 1.2, -1.52, ({ ROT, GELB, rgb(90, 230, 120) })[k + 2], NEON, { ab = 3 }) end
	-- Kopf: Scheinwerfer, Warnlicht, Fahne
	z.k(2.7, 0.3, 2.7, 0, 14.7, 0, SCHWARZ, RIFFEL)
	z.k(1.7, 0.8, 0.5, 0, 15.3, -1.05, SCHWARZ, METALL, { ab = 2, r = dreh(-34, 0, 0) })
	z.k(1.5, 0.6, 0.08, 0, 15.13, -1.27, WARM, NEON, { ab = 2, r = dreh(-34, 0, 0) })
	local l = z.ball(0.7, -0.8, 15.2, 0.8, ROT, NEON)
	if l then table.insert(b.blinker, l) end
	z.w(0.16, 5.4, 0.8, 17.4, 0.8, HELL, METALL)
	b.fahne = {}
	local n = if b.guete >= 3 then 6 elseif b.guete == 2 then 4 else 1
	local breit = 3.6 / n
	for i = 1, n do
		local p = z.k(breit + 0.04, 1.9, 0.07, 0.8 + (i - 0.5) * breit, 19, 0.8, if i == n and n > 1 then WEISS else T, STOFF, { n = "Fahne" })
		table.insert(b.fahne, p)
	end
	b.takt = function(dt: number, jetzt: number)
		if n < 2 then return end
		local c = b.ort * CFrame.new(0.8, 19 + b.hub, 0.8)
		for i, p in b.fahne do
			c *= CFrame.Angles(0, math.sin(jetzt * 4.2 - i * 0.9) * 0.09 * i ^ 0.7, 0)
			p.CFrame = c * CFrame.new(breit / 2, 0, 0)
			c *= CFrame.new(breit, 0, 0)
		end
	end
end

-- ---------- 8. Raketenlager ----------
-- Klotz 12,6 × 8,2 × 5,2, vorn Panzerglas: dahinter das Regal mit Raketen in echter Bemalung, Fässer und Lampen, davor ein Laufkran
local function lager(b: any)
	local z, T = b.z, b.team
	z.k(13, 0.3, 5.8, 0, 0.15, -0.2, BETON2, STEIN)
	z.k(11.2, 7.6, 0.5, 0, 3.9, 2.35, BETON2, STEIN) -- genau zwischen die Seitenwände (innen bei 5,6): Lief sie bis nach außen durch, flackerten beide Farben auf derselben Fläche
	z.k(13.1, 0.6, 5.8, 0, 7.9, -0.1, DUNKEL, METALL)
	z.k(13.1, 0.3, 0.12, 0, 7.95, -3.04, T, NEON)
	for _, s in BEIDE do
		z.k(0.7, 7.6, 5.2, s * 5.95, 3.9, 0, BETON, STEIN)
		z.k(0.72, 7.2, 0.1, s * 5.95, 3.7, -2.64, GELB, nil, { ab = 2 })
		for k = 0, 5 do z.k(0.6, 0.4, 0.06, s * 5.95, 0.8 + k * 1.2, -2.69, SCHWARZ, nil, { ab = 3, r = dreh(0, 0, 28) }) end
		z.k(0.34, 6.9, 0.34, s * 5.2, 3.7, -2.1, rgb(226, 128, 40), METALL)
		z.k(0.34, 6.9, 0.34, s * 5.2, 3.7, 1, rgb(226, 128, 40), METALL, { ab = 2 })
		z.k(2.6, 0.14, 0.5, s * 2.7, 7.52, -1.3, WARM, NEON, { ab = 2 })
		-- Dachlüfter
		z.k(1.8, 0.5, 1.8, s * 3.4, 8.4, 0.4, STAHL, METALL, { ab = 3 })
	end
	for i, y in { 0.62, 3.95 } do
		z.k(10.2, 0.3, 0.4, 0, y, -2.1, rgb(226, 128, 40), METALL)
		z.k(10.2, 0.3, 0.4, 0, y, 0.3, rgb(226, 128, 40), METALL, { ab = 2 })
		for k = -1, 1 do z.k(0.4, 0.4, 2.8, k * 2.6 - 0.8, y + 0.3, -0.9, SCHWARZ, METALL, { ab = if i == 1 then 2 else 3 }) end
	end
	-- Panzerglas mit Klammern: Der Klotz ist fest, also muss man auch sehen, woran man anstößt
	z.k(11.24, 7.3, 0.1, 0, 3.95, -2.5, rgb(206, 232, 244), GLAS, { t = 0.8, g = 0.08, n = "Scheibe" })
	for _, s in BEIDE do
		for _, y in { 0.75, 3.95, 7.1 } do z.k(0.5, 0.7, 0.24, s * 5.4, y, -2.5, SCHWARZ, METALL, { ab = 2 }) end
	end
	-- Raketen liegen quer im Regal, Spitze nach links
	b.lager = {}
	local function legen(id: string, mal: number, x: number, y: number, q: number, ab: number?)
		if b.guete < (ab or 1) then return end
		for nr, Rk in RD.RAKETEN do
			if Rk.id == id then
				local w = Raketenbild.modell(nr, math.max(1, b.guete - 1), mal)
				w.Name = "Lagerrakete"
				w.CFrame = b.ort * CFrame.new(x, y, q) * CFrame.Angles(0, PI / 2, 0) * CFrame.Angles(0, 0, PI / 4)
				w.Parent = b.modell
				table.insert(b.lager, { teil = w, lage = w.CFrame })
			end
		end
	end
	legen("hammer", 0.86, -0.8, 2.25, -0.9)
	legen("emp", 0.86, -1.2, 5.55, -0.9)
	legen("heuler", 0.95, 3.7, 5, -0.9, 2)
	-- Fässer neben dem Hammer
	for k = 0, 1 do
		z.w(1.25, 1.9, 4.2, 1.3, -1.6 + k * 1.5, if k == 0 then rgb(196, 70, 52) else rgb(70, 120, 190), METALL)
		for _, y in { 0.85, 1.75 } do z.w(1.33, 0.14, 4.2, y, -1.6 + k * 1.5, SCHWARZ, METALL, { ab = 3 }) end
	end
	-- Laufkran an der Dachkante
	z.k(11, 0.3, 0.3, 0, 7.4, -2.8, GELB, METALL, { ab = 2 })
	if b.guete >= 2 then
		local g = gruppe(b, CFrame.new(0, 7.2, -2.88))
		g.k(1.3, 0.5, 0.5, 0, 0, 0, SCHWARZ, METALL)
		g.w(0.12, 0.9, 0, -0.6, 0, HELL, METALL)
		g.k(0.5, 0.3, 0.3, 0, -1.1, 0, GELB, METALL)
		g.k(0.14, 0.4, 0.2, 0.18, -1.35, 0, GELB, METALL)
		b.takt = function(dt: number, jetzt: number) g.setzen(CFrame.new(math.sin(jetzt * 0.35) * 4.4, 7.2, -2.88)) end
	end
	if b.guete >= 3 then b.leuchte = lampe(ort(b, 0, 6.6, -2.2), WARM, 13, 1.3) end
end

-- ---------- Aufstellen ----------
-- brand: so viel größer brennt es · feld: gehört keinem Team, steht zwischen den Basen (Feldbild.luau) · nah: ab hier (Studs) eine Stufe einfacher
-- luft: hängt über dem Boden (Aufklärungsdrohne)
type Plan = { bauen: (any) -> (), brand: number?, feld: boolean?, nah: number?, luft: boolean? }
local PLAN_BRAND = 2.2 -- der Kern ist groß: So viel größer sind seine Flammen und Wolken
local PLAN: { [string]: Plan } = {
	kern = { bauen = kern, brand = PLAN_BRAND },
	tur = { bauen = turm },
	flak = { bauen = abwehr },
	shd = { bauen = schildwerk },
	mine = { bauen = presse },
	silo = { bauen = schacht },
	mast = { bauen = mast },
	stoer = { bauen = stoer },
	lager = { bauen = lager },
}
BB.PLAN = PLAN
BB.jeBild = nil :: (() -> ())? -- läuft in jedem Bild mit (Kaufbau.luau: Mörsergranaten)
BB.beiAufstellen = nil :: ((any) -> ())? -- (b) ein Bauwerk steht da; b.neuAb ist bei einem frisch gekauften gesetzt
BB.beiAusbau = nil :: ((any, number) -> ())? -- (b, neue Stufe) gleich wird es in der neuen Stufe gebaut
BB.werkzeug = { gruppe = gruppe, ort = ort, lampe = lampe, ring = ring } -- für Feldbild.luau

local function ordner(): Instance
	local o = workspace:FindFirstChild("Basenbild")
	if not o then
		o = Instance.new("Folder")
		o.Name = "Basenbild"
		o.Parent = workspace
	end
	return o :: Instance
end
local function basen(): Instance?
	local karte = workspace:FindFirstChild("Karte")
	return karte and karte:FindFirstChild("Basen")
end
local function kernVon(o: Instance, team: number): BasePart?
	for _, k in o:GetChildren() do
		if k:GetAttribute("Basis") == "kern" and k:GetAttribute("Team") == team then return k :: BasePart end
	end
	return nil
end
-- Der Klotz des Servers wird nur auf diesem Rechner unsichtbar
local function verhuellen(k: BasePart, weg: boolean)
	local wert = if weg then 1 else 0
	k.LocalTransparencyModifier = wert
	for _, t in k:GetDescendants() do
		if t:IsA("BasePart") then t.LocalTransparencyModifier = wert end
	end
end

-- Wohin zeigt vorn? Klötze stehen gerade auf der Karte, also immer entlang einer Achse
local function vorn(k: BasePart, art: string, o: Instance): Vector3
	local p = k.Position
	if PLAN[art].feld then return Vector3.new(0, 0, -1) end
	if art == "lager" then return Vector3.new(if p.X > 0 then -1 else 1, 0, 0) end -- mit dem Rücken an der Mauer hinter der Basis
	local heim = kernVon(o, k:GetAttribute("Team") :: number)
	if k.Size.X > k.Size.Z + 0.5 then return Vector3.new(0, 0, if p.Z > 0 then -1 else 1) end -- lang und schmal, entlang x (Sandsäcke, Draht)
	if art == "mast" then
		for _, s in o:GetChildren() do
			if s:GetAttribute("Basis") == "silo" and s:GetAttribute("Team") == k:GetAttribute("Team") then
				local v = (s :: BasePart).Position - p
				return Vector3.new(v.X, 0, v.Z).Unit
			end
		end
	end
	local f = heim and heim:GetAttribute("Richtung")
	if type(f) == "number" then
		return if math.abs(math.cos(f)) >= math.abs(math.sin(f)) then Vector3.new(math.sign(math.cos(f)), 0, 0) else Vector3.new(0, 0, math.sign(math.sin(f)))
	end
	return Vector3.new(if p.X > 0 then -1 else 1, 0, 0)
end

-- So ausführlich soll es gerade sein: die eingestellte Grafik-Stufe, bei kleinen Dingen in der Ferne eine weniger
local function guete(k: BasePart, art: string, jetzt: number?): number
	local stufe = math.clamp(Leistung.stufe, 1, 3)
	local nah, cam = PLAN[art].nah, workspace.CurrentCamera
	if not nah or not cam or stufe == 1 then return stufe end
	local weit = (cam.CFrame.Position - k.Position).Magnitude
	-- Spielraum, damit es an der Grenze nicht dauernd umgebaut wird
	if jetzt == stufe - 1 and weit > nah * 0.9 or weit > nah * 1.1 then return stufe - 1 end
	return stufe
end
-- Stufe eines Bauwerks oder Ausbau der ganzen Basis (am Kern): Ändert sie sich, wird neu gebaut
local function stufeVon(k: Instance): number
	return ((k:GetAttribute("Stufe") or k:GetAttribute("Ausbau")) :: any) or 1
end
local ruinen: { { modell: Model, ort: Instance?, pos: Vector3, bis: number } } = {} -- gefallene Kerne; alle gegen alle: bis der neue kommt
local altTeile: { [Instance]: { [string]: boolean } } = {} -- gerade ausgebaut: die Teile der alten Stufe
local function aufstellen(k: BasePart, art: string, o: Instance)
	local g = k.Size
	local liegt = art == "silo" -- die Walze steht hochkant: ihre Höhe ist die Länge
	local hoch, breit = if liegt then g.X else g.Y, if liegt then g.Y else g.X
	-- Was auf dem Feld liegt (Schrott, Kiste, Ständer), steht dort, wo der Server es hingestellt hat: auch unten im Graben oder Trichter, nicht darüber
	local fuss = Vector3.new(k.Position.X, if PLAN[art].feld and art ~= "funk" then k.Position.Y - g.Y / 2 else 0, k.Position.Z)
	local team = (k:GetAttribute("Team") or -1) :: number
	local T = if team >= 0 then Bau.farbe(D.TEAMFARBEN[team + 1][1]) else HELL
	local m = Instance.new("Model")
	m.Name = "Basis_" .. art
	local b: any = {
		art = art, klotz = k, modell = m, ort = CFrame.lookAt(fuss, fuss + vorn(k, art, o)), hoch = hoch, breit = breit, seite = team, stufe = stufeVon(k),
		guete = guete(k, art), team = T, teamDunkel = T:Lerp(SCHWARZ, 0.32), fest = {}, lagen = {}, gruppen = {}, licht = {}, blinker = {}, ringe = {}, turbinen = {},
		zahl = 0, hub = 0, strom = true, schaden = 0, saat = (math.abs(k.Position.X * 7.3 + k.Position.Z * 3.1) % 10) / 10, gier = 0, nick = 0, zielBis = 0, brandWeit = PLAN[art].brand,
	}
	b.z = werk(b)
	PLAN[art].bauen(b)
	if art == "kern" then -- der neue Kern steht, wo die Ruine des alten brennt
		for i = #ruinen, 1, -1 do
			if (ruinen[i].pos - fuss).Magnitude < 3 then
				ruinen[i].modell:Destroy()
				table.remove(ruinen, i)
			end
		end
	end
	if BB.beiAufstellen then BB.beiAufstellen(b) end -- für andere Module: aufgerufen mit dem Bau, sobald sein Bild steht (zurzeit hört niemand zu)
	local heim = if art == "silo" then kernVon(o, team) else nil
	if heim then
		local f = heim:GetAttribute("Richtung")
		platz(b, team, if type(f) == "number" then f else 0, heim.Position, heim:GetAttribute("Stellung") == true)
	end
	local alt = altTeile[k]
	altTeile[k] = nil
	if alt then
		if art ~= "kern" then Rkregung.bauStart(b, alt) end
	elseif k:GetAttribute("Neu") then
		b.neuAb = os.clock()
		Rkregung.bauStart(b)
	end
	m.Parent = ordner()
	verhuellen(k, true)
	BB.bauten[k] = b
	if PLAN[art].feld then BB.feldteile += b.zahl else BB.teile += b.zahl end
	if b.zuege then
		for _, x in b.gruppen do x.setzen(x.lage) end
	end
	if b.neuAb then
		Effekte.ring(fuss + Vector3.new(0, 0.4, 0), T, breit * 2.4, 0.6)
	end
end

-- Ein Modell ohne Server-Klotz, mitten im Nichts: für das Bild einer Ware im Menü (client/Kaufbau.luau)
function BB.entwurf(m: Model, T: Color3, stufe: number, gu: number): any
	local b: any = {
		art = "", modell = m, ort = NULL, hoch = 5, breit = 4, seite = 0, stufe = stufe, guete = gu, team = T, teamDunkel = T:Lerp(SCHWARZ, 0.32), fest = {}, lagen = {}, gruppen = {}, licht = {}, blinker = {}, ringe = {},
		turbinen = {}, zahl = 0, hub = 0, strom = true, schaden = 0, saat = 0.3, gier = 0, nick = 0, zielBis = 0,
	}
	b.z = werk(b)
	return b
end

-- ---------- Zerbrechen ----------
-- Fällt ein Bauwerk, kippen seine hohen Stücke um wie gefällte Bäume, die übrigen fliegen auseinander, prallen auf, rollen aus und legen sich flach hin.
-- Im Gefecht räumen sie sich nach kurzer Zeit weg; fällt eine ganze Basis, bleiben sie liegen, bis das Match vorbei ist (Rkfinale.luau)
local brocken: { any } = {}
BB.BROCKEN = { 0, 12, 22 } -- so viele Stücke je Bauwerk (Niedrig, Mittel, Hoch); der Kern doppelt so viele
BB.TRUEMMERFELD = { 0, 60, 120 } -- fällt eine Basis: so viele Stücke zusammen
BB.KIPPEN = { 0, 2, 4 } -- so viele davon kippen um; der Kern doppelt so viele
local LIEGT_ENDE = 9 -- so lange liegen die Stücke einer gefallenen Basis höchstens (die Karte wird meist vorher abgebaut)
local SCHWER = 62
local function zerbrechen(b: any, lang: boolean?)
	local n = BB.BROCKEN[b.guete] * (if b.art == "kern" then 2 else 1)
	if lang then
		-- Der Kern bekommt seine Stücke ganz, die Bauwerke teilen sich den Rest
		local rest = BB.TRUEMMERFELD[b.guete] - #brocken - (if b.art == "kern" then 0 else BB.BROCKEN[b.guete] * 2)
		n = math.min(n, if b.art == "kern" then rest else math.max(3, math.floor(rest / 5)), math.max(0, rest))
	end
	if n <= 0 then return end
	local liste: { BasePart } = {}
	for _, p in b.modell:GetDescendants() do
		if p:IsA("BasePart") and p.Name == "Basis" and p.Transparency < 0.5 then
			local g = p.Size
			if g.Y > 0.3 and g.X * g.Y * g.Z > 0.5 and p.Position.Y > 0.5 then table.insert(liste, p) end
		end
	end
	table.sort(liste, function(x: BasePart, y: BasePart) return x.Size.X * x.Size.Y * x.Size.Z > y.Size.X * y.Size.Y * y.Size.Z end)
	local o = W.ordner()
	local mitte = b.ort.Position + Vector3.new(0, b.hoch * 0.4, 0)
	local kippen = BB.KIPPEN[b.guete] * (if b.art == "kern" then 2 else 1)
	for i = 1, math.min(n, #liste) do
		local p = liste[i]
		local halt = p:FindFirstChildOfClass("Weld")
		if halt then halt:Destroy() end
		local g = p.Size
		local weg = p.Position - mitte
		local v = Vector3.new(weg.X, 0, weg.Z)
		v = if v.Magnitude > 0.2 then v.Unit else Vector3.new(math.cos(i * 2.4), 0, math.sin(i * 2.4))
		-- Hohe, schmale Stücke (Türme, Masten, Wände) bleiben ganz und kippen nach außen um
		local cf = p.CFrame
		local kipp: any = nil
		if kippen > 0 and g.Y >= 3 and g.Y >= 1.3 * math.min(g.X, g.Z) and cf.UpVector.Y > 0.9 then
			kippen -= 1
			if math.max(g.X, g.Z) > 7 then
				g = Vector3.new(math.min(g.X, 7), g.Y, math.min(g.Z, 7))
				p.Size = g
			end
			-- Es kippt über seine untere Kante, und zwar über die, die am weitesten nach außen zeigt: So liegt es am Ende flach
			local r, l = cf.RightVector, cf.LookVector
			local quer = math.abs(r:Dot(v)) > math.abs(l:Dot(v))
			local seite = if quer then r * math.sign(r:Dot(v)) else l * (if l:Dot(v) < 0 then -1 else 1)
			seite = Vector3.new(seite.X, 0, seite.Z).Unit
			local halb = (if quer then g.X else g.Z) / 2
			local fuss = cf.Position + seite * halb - Vector3.new(0, g.Y / 2, 0)
			kipp = { fuss = fuss, rest = cf - fuss, achse = Vector3.yAxis:Cross(seite), w = 0, dw = 0.5 + math.random() * 0.9, seite = seite, v = 2 + math.random() * 5, vy = 0, lang = g.Y }
		else
			local gross = math.max(g.X, g.Y, g.Z)
			-- Riesige Platten als Ganzes durch die Luft fliegen zu lassen sähe albern aus: Sie werden kleiner
			if gross > 4 then p.Size = g * (4 / gross) end
		end
		p.Anchored = true
		p.CastShadow = false
		p.Name = "Brocken"
		Wappen.spaeter(p, Enum.NormalId.Front, nil, "", 1)
		p.Color = p.Color:Lerp(SCHWARZ, 0.45)
		p.Material = if p.Material == NEON then METALL else p.Material
		p.Parent = o
		local dreh = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.49)
		table.insert(brocken, { teil = p, lage = cf, v = v * (7 + math.random() * 13) + Vector3.new(0, 16 + math.random() * 22, 0), achse = dreh.Unit, dreh = 3 + math.random() * 7, t = 0,
			halb = math.min(p.Size.X, p.Size.Y, p.Size.Z) / 2 + 0.05, bis = (if lang then LIEGT_ENDE else 2.6) + math.random() * 0.9, kipp = kipp, ruht = nil, dicht = false })
	end
end
function BB.brockenZahl(): number return #brocken end
-- Drehung, in der das Stück flach liegt: Seine dünnste Seite zeigt nach oben, die Richtung bleibt
local function flach(lage: CFrame, g: Vector3): CFrame
	local auf, seit = lage.UpVector, lage.RightVector -- welche eigene Achse nach oben soll
	if g.X <= g.Y and g.X <= g.Z then auf, seit = lage.RightVector, lage.UpVector elseif g.Z <= g.Y then auf, seit = lage.LookVector, lage.RightVector end
	local ziel = if auf.Y >= 0 then Vector3.yAxis else -Vector3.yAxis
	local achse = auf:Cross(ziel)
	if achse.Magnitude < 1e-3 then return CFrame.fromAxisAngle(if seit.Magnitude > 0.5 then seit else Vector3.xAxis, 0) * lage.Rotation end
	return CFrame.fromAxisAngle(achse.Unit, math.acos(math.clamp(auf:Dot(ziel), -1, 1))) * lage.Rotation
end
local function kippBild(x: any, dt: number)
	local k = x.kipp
	-- Der Fuß rutscht nach außen und sackt ab, oben fällt es immer schneller
	if k.fuss.Y > 0.05 then
		k.vy -= SCHWER * dt
		k.fuss += Vector3.new(0, k.vy * dt, 0)
		if k.fuss.Y < 0.05 then k.fuss = Vector3.new(k.fuss.X, 0.05, k.fuss.Z) end
	end
	k.v *= math.exp(-2.4 * dt)
	k.fuss += k.seite * (k.v * dt)
	k.dw += (1.5 * SCHWER / math.max(3, k.lang)) * math.sin(k.w) * dt
	k.w += k.dw * dt
	if k.w >= PI / 2 then
		k.w = PI / 2
		if k.dw > 0.9 then
			k.dw *= -0.22 -- schlägt auf, federt einmal nach
			if k.lang > 5 then Knallbild.tupfer(k.fuss + k.seite * k.lang * 0.6, BETON) end -- Staub, wo es aufschlägt
		elseif k.fuss.Y <= 0.06 and k.v < 0.3 then
			x.ruht = true
		else
			k.dw = 0
		end
	end
	x.lage = CFrame.new(k.fuss) * CFrame.fromAxisAngle(k.achse, k.w) * k.rest
end
local function brockenBild(dt: number)
	local cam = workspace.CurrentCamera
	local auge = if cam then cam.CFrame.Position else Vector3.zero
	for i = #brocken, 1, -1 do
		local x = brocken[i]
		x.t += dt
		if x.t > x.bis + 0.5 or not x.teil.Parent then
			x.teil:Destroy()
			table.remove(brocken, i)
			continue
		end
		if x.ruht == nil then
			if x.kipp then
				kippBild(x, dt)
			else
				x.v += Vector3.new(0, -SCHWER * dt, 0)
				local p = x.lage.Position + x.v * dt
				if p.Y < x.halb then
					p = Vector3.new(p.X, x.halb, p.Z)
					local eben = Vector3.new(x.v.X, 0, x.v.Z)
					if x.v.Y < -12 then
						x.v = eben * 0.6 + Vector3.new(0, -x.v.Y * 0.32, 0)
						x.dreh *= 0.6
					elseif eben.Magnitude > 2 then
						-- rollt aus: Die Achse liegt quer zur Richtung, und es dreht sich so schnell, wie es vorankommt
						x.v = eben * math.exp(-4.5 * dt)
						x.achse = Vector3.yAxis:Cross(eben.Unit)
						x.dreh = math.min(7, eben.Magnitude / (x.halb * 2.4))
					else
						x.ruht = 0 -- jetzt legt es sich flach hin
						x.von, x.zu = CFrame.new(p) * x.lage.Rotation, CFrame.new(p.X, x.halb, p.Z) * flach(x.lage, x.teil.Size)
					end
				end
				x.lage = CFrame.new(p) * CFrame.fromAxisAngle(x.achse, x.dreh * dt) * x.lage.Rotation
			end
			x.teil.CFrame = x.lage
		elseif x.ruht ~= true then
			x.ruht = math.min(1, x.ruht + dt * 5)
			x.teil.CFrame = x.von:Lerp(x.zu, x.ruht * (2 - x.ruht))
			if x.ruht >= 1 then x.ruht = true end
		end
		local dicht = (auge - x.lage.Position).Magnitude < 12 -- eine Platte direkt vor der Kamera verdeckte alles (auch eine, die schon liegt: Die Kamera fährt zurück)
		if dicht ~= x.dicht then
			x.dicht = dicht
			x.teil.LocalTransparencyModifier = if dicht then 1 else 0
		end
		if x.t > x.bis then x.teil.Transparency = math.min(1, (x.t - x.bis) * 2) end
	end
end

-- Vom Kern bleibt eine brennende Ruine stehen: vier abgebrochene Ecktürme, Mauerzacken, die abgerutschte Dachplatte, der offene Reaktor.
-- Das Match ist da schon entschieden; sie steht nur noch für die letzten Sekunden und verschwindet mit der Karte
local ECKEN = { { -1, -1, 6.2 }, { 1, -1, 2.4 }, { -1, 1, 3.4 }, { 1, 1, 7.4 } } -- Seite links/rechts, vorn/hinten, Höhe
local ZACKEN = { { 2.6, 1, 3.3 }, { 1.2, 3.6, 2 }, { 3, 0.8, 1.6 }, { 1.7, 2.6, 4 } }
local function ruine(b: any, o: Instance?)
	local m = Instance.new("Model")
	m.Name = "Ruine"
	local r: any = { guete = b.guete, ort = b.ort, modell = m, fest = {}, lagen = {}, licht = {}, zahl = 0 }
	local z = werk(r)
	local russ, kohle, rot = rgb(62, 60, 64), rgb(26, 24, 26), b.team:Lerp(SCHWARZ, 0.5)
	z.k(14.7, 0.5, 14.7, 0, 0.25, 0, BETON2:Lerp(kohle, 0.45), STEIN)
	z.k(12.6, 0.3, 12.6, 0, 0.62, 0, kohle, STEIN)
	for i, e in ECKEN do
		local x, q, h = e[1] * 5.22, e[2] * 5.22, e[3]
		z.k(3.3, h, 3.3, x, 0.5 + h / 2, q, russ, METALL)
		z.keil(3.3, 1.9, 3.3, x, 0.5 + h + 0.95, q, russ:Lerp(kohle, 0.4), METALL, { r = dreh(0, i * 90, 0) }) -- schräge Bruchkante
		z.k(3.7, 1.5, 3.7, e[1] * 5.2, 0.95, e[2] * 5.2, BETON2:Lerp(kohle, 0.3), STEIN, { ab = 2 })
		z.k(0.26, h * 0.6, 0.12, x, 0.8 + h * 0.4, e[2] * 6.9, GLUT, NEON, { ab = 2 })
	end
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		for k = -1, 1 do
			local h = ZACKEN[i + 1][k + 2]
			z.k(2.35, h, 1, k * 2.3, 0.6 + h / 2, -5.9, if k == 0 then rot else russ, METALL, { r = dreh(k * 6, 0, k * 3) })
			z.keil(1, 1.1, 2.3, k * 2.3, 0.6 + h + 0.5, -5.9 - k * h * 0.05, russ, METALL, { ab = 2, r = dreh(0, if (i + k) % 2 == 0 then 90 else -90, 0) })
		end
	end
	z.vor = NULL
	z.k(8.6, 0.7, 6.2, 1.3, 3.5, 0.9, SCHWARZ, RIFFEL, { r = dreh(10, 22, 29) }) -- Dachplatte, gegen den höchsten Turm gerutscht
	z.k(4.4, 1.7, 0.4, -1.9, 1.7, -3.7, rot, METALL, { r = dreh(52, -26, 8) }) -- Wappenplatte
	z.ball(4.4, -2, 1.9, 1.7, GLUT, NEON) -- der Reaktor liegt offen
	for k = 0, 3 do z.k(2.1, 3, 0.4, -2 + math.cos(k * 1.7) * 2.2, 1.7 + k % 2 * 0.5, 1.7 + math.sin(k * 1.7) * 2.2, russ, METALL, { ab = 2, r = dreh(0, 90 - math.deg(k * 1.7), 0) * dreh(18, 0, k * 14) }) end
	for i = 1, 14 do -- Geröll ringsum
		local w, weit, s = i * 2.4, 7.8 + i * 37 % 10 * 0.42, 0.6 + i * 53 % 10 * 0.12
		z.k(s * 1.5, s, s * 1.1, math.cos(w) * weit, s * 0.42, math.sin(w) * weit, if i % 4 == 0 then rot elseif i % 2 == 0 then russ else BETON2:Lerp(kohle, 0.35), if i % 2 == 0 then METALL else STEIN, { ab = i % 3 + 1, r = dreh(i * 17, i * 71, i * 29) })
	end
	local viel = BRANDRATE[r.guete]
	local gross = PLAN_BRAND
	local p = brandstelle(r, -2, 3, 1.7, Vector3.new(5, 0.4, 5), gross)
	brennen(p, 15 * viel, 16 * viel, 9 * viel)
	if r.guete >= 2 then
		brennen(brandstelle(r, 5.2, 3.6, -5.2, Vector3.new(2.6, 0.4, 2.6), gross * 0.7), 5 * viel, 12 * viel, 0)
		brennen(brandstelle(r, -4.6, 1.6, -6.8, Vector3.new(3, 0.4, 0.6), gross * 0.6), 0, 12 * viel, 0)
	end
	if r.guete >= 3 then lampe(p, GLUT, 26, 2.6) end
	m.Parent = ordner()
	table.insert(ruinen, { modell = m, ort = o, pos = b.ort.Position, bis = if b.klotz:GetAttribute("Stellung") then os.clock() + RkAlle.WIEDER + 3 else math.huge })
end
function BB.ruinenZahl(): number return #ruinen end

-- Der Server sagt bei jedem zerstörten Bauwerk Bescheid, bevor er seinen Klotz löscht; beim Abbau der Karte sagt er nichts
local gefallen: { { ort: Vector3, bis: number } } = {}
function BB.zerstoert(pos: any)
	if typeof(pos) ~= "Vector3" then return end
	local p: Vector3 = pos
	table.insert(gefallen, { ort = Vector3.new(p.X, 0, p.Z), bis = os.clock() + 2 })
end
local function warZerstoert(b: any): boolean
	local ja = false
	for i = #gefallen, 1, -1 do
		if (gefallen[i].ort - b.ort.Position).Magnitude < 2 then ja = true end
		if ja or os.clock() > gefallen[i].bis then table.remove(gefallen, i) end
		if ja then break end
	end
	return ja
end

local function abraeumen(k: Instance, kaputt: boolean, o: Instance?, lang: boolean?)
	local b = BB.bauten[k]
	if not b then return end
	BB.bauten[k] = nil
	if PLAN[b.art].feld then BB.feldteile -= b.zahl else BB.teile -= b.zahl end
	if b.weg then b.weg(o ~= nil and k.Parent == nil) end
	if kaputt then
		zerbrechen(b, lang)
		if b.art == "kern" then ruine(b, o) end
	end
	b.modell:Destroy()
	if k.Parent then verhuellen(k :: BasePart, false) end
end

-- Eine ganze Basis fällt: Rkfinale.luau sagt, wann welches Bauwerk dran ist. So lange bleibt sein Bild stehen, auch wenn der Klotz des Servers schon weg ist
Rkfinale.beiFall = function(pos: Vector3)
	local o = basen()
	if not o then return end
	for k, b in BB.bauten do
		local p = b.ort.Position
		if Vector3.new(p.X - pos.X, 0, p.Z - pos.Z).Magnitude < 2 then
			if k.Parent == o then BB.zerstoert(pos) else abraeumen(k, true, o, true) end
			return
		end
	end
end

-- ---------- Ein Kern fällt: Alle sehen hin ----------
-- Das Match ist entschieden. Der Server wartet noch RK.NACHSPIEL Sekunden, so lange zeigt die Kamera die untergehende Basis; danach übernimmt das Siegertreppchen
local fall: { pos: Vector3, weg: Vector3, quer: Vector3, ab: number, ruhig: boolean }? = nil
BB.FALLSEK = 4.7 -- so lange dauert die Fahrt; sie läuft weiter, bis die Siegerehrung ihre Kamera hat (höchstens BB.FALLENDE)
BB.FALLENDE = 6.6
function BB.kernfall(pos: any)
	if typeof(pos) ~= "Vector3" then return end
	local p: Vector3 = pos
	local weg = Vector3.new(-p.X, 0, -p.Z) -- von vorn, also aus der Mitte des Feldes: Dort steht keine Wand im Bild
	weg = if weg.Magnitude > 1 then weg.Unit else Vector3.new(0, 0, -1)
	local ruhig = false
	pcall(function() ruhig = GuiService.ReducedMotionEnabled == true end)
	BB.zerstoert(p)
	fall = { pos = p, weg = weg, quer = Vector3.new(-weg.Z, 0, weg.X), ab = os.clock(), ruhig = ruhig }
end
function BB.fallAus() fall = nil end
function BB.faehrt(): boolean return fall ~= nil end
function BB.kamera(cam: Camera): boolean
	local f = fall
	if not f then return false end
	local t = os.clock() - f.ab
	if t > BB.FALLENDE then
		fall = nil
		return false
	end
	local x = t / BB.FALLSEK
	-- Erst schiebt sich die Kamera langsam heran, der große Schlag drückt sie zurück, dann hebt sich der Blick mit der Rauchsäule
	local s = t - Rkfinale.HAUPT
	local nachher = if s > 0 then 1 - math.exp(-1.9 * s) else 0
	local weit = 39 - 5 * math.clamp(t / Rkfinale.HAUPT, 0, 1) + 8 * nachher
	local von = f.pos + f.weg * weit + f.quer * (9 - 12 * x) + Vector3.new(0, 15 + 5 * x, 0)
	local nach = f.pos + Vector3.new(0, 7 + 2 * x + 5 * nachher, 0)
	if not f.ruhig then
		-- Vor dem Schlag ein Grollen, das wächst; danach ein Ruck, der weich ausklingt: je später, desto langsamer schwankt es
		local stark = if s < 0 then 0.1 + 0.28 * (t / Rkfinale.HAUPT) ^ 2 else 1.1 * math.exp(-1.5 * s)
		local w = if s < 0 then t * 50 else 50 * (1 - math.exp(-0.9 * s)) / 0.9 + 50 * Rkfinale.HAUPT
		nach += Vector3.new(math.sin(w * 1.15) * 0.7, math.sin(w) * 0.6, math.sin(w * 0.87) * 0.7) * stark
	end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 66 + (if f.ruhig or s < 0 then 0 else 7 * math.exp(-2.6 * s))
	cam.CFrame = CFrame.lookAt(von, nach)
	cam.Focus = CFrame.new(f.pos) -- sonst zeichnet Roblox nur die Gegend um die eigene Figur
	return true
end

-- ---------- Nachsehen, was der Server hingestellt hat ----------
-- Höchstens ein Bauwerk je Aufruf: Ein Kern hat gut 150 Teile, zwei auf einmal wären ein Ruckler
function BB.pruefen(): boolean
	local o = basen()
	for k, b in BB.bauten do
		if not o or k.Parent ~= o then
			if o and Rkfinale.haelt(b.ort.Position) then continue end -- der Klotz ist weg, das Bild ist noch nicht an der Reihe
			abraeumen(k, o ~= nil and warZerstoert(b), o)
			continue
		end
		local soll = guete(k :: BasePart, b.art, b.guete)
		if b.guete ~= soll or b.stufe ~= stufeVon(k) then
			local besser = b.guete == soll
			if BB.beiAusbau and besser then BB.beiAusbau(b, stufeVon(k)) end
			if besser and b.art ~= "kern" then altTeile[k] = Rkregung.merken(b) end
			abraeumen(k, false)
			if besser then -- ausgebaut: Lichtring und Funken, dann steht er mit neuen Rohren da
				Effekte.ring(b.ort.Position + Vector3.new(0, 0.5, 0), b.team, b.breit * 3, 0.7)
				Effekte.funken(b.ort.Position + Vector3.new(0, b.hoch * 0.7, 0), b.team, 3)
			end
		end
	end
	for i = #ruinen, 1, -1 do -- andere Karte: Die Ruine gehört zur alten
		if ruinen[i].ort ~= o or os.clock() > ruinen[i].bis then
			ruinen[i].modell:Destroy()
			table.remove(ruinen, i)
		end
	end
	if not o then
		for _, x in brocken do x.teil:Destroy() end -- die Karte ist weg: Ihre Trümmer auch
		table.clear(brocken)
		BB.fallAus()
		return true
	end
	for _, k in o:GetChildren() do
		local art = k:GetAttribute("Basis")
		if type(art) == "string" and PLAN[art] and not BB.bauten[k] and k:IsA("BasePart") then
			-- Turm, Mast und Schacht richten sich nach dem Kern: erst wenn er da ist
			if art == "kern" or PLAN[art].feld or kernVon(o, k:GetAttribute("Team") :: number) then
				aufstellen(k, art, o)
				return false
			end
		end
	end
	return true
end

-- ---------- Was von außen kommt ----------
-- Ein Turm schießt: Er dreht sich hin, ein Rohr stößt zurück. Gibt zurück, wo die Kugel herauskommt (nil: kein Modell, dann gilt der Ort vom Server)
function BB.schuss(klotz: any, ziel: any): Vector3?
	local b: any = if klotz then BB.bauten[klotz] else nil
	local muendung: any = if b then b.muendung else nil
	if muendung == nil or typeof(ziel) ~= "Vector3" then return nil end
	b.ziel, b.zielBis = ziel, os.clock() + 1.4
	local pos: Vector3, cf: CFrame = (muendung :: any)(ziel)
	b.stoss = 1
	local mehr: any = b.beiSchuss
	if mehr ~= nil then (mehr :: (number) -> ())(b.lauf) end
	local cam = workspace.CurrentCamera
	local weit = if cam then (cam.CFrame.Position - pos).Magnitude else 999
	Rkregung.schuss(b, cf, weit)
	if weit < 130 then
		local p = feuerOrt()
		p.CFrame = cf
		W.ausstossen(p, "Stich", if b.art == "flak" then 5 else 3)
		W.ausstossen(p, "Pulver", if b.art == "flak" then 8 else 2)
	end
	return pos
end
-- Vom Startschacht: siehe b.start oben
function BB.amSchacht(was: string, r: any): boolean
	for _, b in BB.bauten do
		if b.start and (b.ort.Position - Vector3.new(r.p0.X, 0, r.p0.Z)).Magnitude < 5 then
			b.start(was, r)
			return true
		end
	end
	return false
end

-- ---------- Jedes Bild ----------
local pruefAb, brandAb, leseAb = 0, 0, 0
local zuckAb, zuckBis, zuckt = 0, 0, false
-- Brennt alles auf einmal, bekommen nur die nächsten Bauten volle Flammen (BB.BRAENDE)
local brandListe: { any } = {}
local function brandVerteilen(auge: Vector3)
	table.clear(brandListe)
	for _, b in BB.bauten do
		if b.schaden > 0 then
			b.brandWeg = (auge - b.ort.Position).Magnitude - (if b.art == "kern" then 40 else 0)
			table.insert(brandListe, b)
		end
	end
	table.sort(brandListe, function(x: any, y: any) return x.brandWeg < y.brandWeg end)
	local voll = BB.BRAENDE[math.clamp(Leistung.stufe, 1, 3)]
	for i, b in brandListe do
		b.brandAnteil = if i <= voll then 1 elseif i <= voll * 3 then 0.35 else 0
		b.tiefAnteil = if i <= 4 then 1 elseif i <= 12 then 0.35 else 0 -- tiefer Rauch: ohne Rücksicht auf die Grafik-Stufe
	end
end
function BB.bild(dt: number)
	local jetzt = os.clock()
	if jetzt >= pruefAb then pruefAb = if BB.pruefen() then jetzt + 0.2 else 0 end
	if #brocken > 0 then brockenBild(dt) end
	if BB.jeBild then BB.jeBild() end
	if next(BB.bauten) == nil then return end
	local cam = workspace.CurrentCamera
	local auge = if cam then cam.CFrame.Position else Vector3.zero
	local tot: { [number]: boolean } = {} -- Seiten ohne Strom (EMP)
	-- Leben und Strom liest er zehnmal je Sekunde vom Klotz des Servers ab, nicht in jedem Bild: Das spart bei vielen Bauten
	local lesen = jetzt >= leseAb
	if lesen then
		leseAb = jetzt + 0.1
		for k, b in BB.bauten do
			b.leben, b.still, b.emp, b.gelesen = k:GetAttribute("Leben"), k:GetAttribute("Still") == true, k:GetAttribute("Emp") == true, true
		end
	end
	for _, b in BB.bauten do
		if b.art == "kern" and b.emp then tot[b.seite] = true end
	end
	-- Ein gemeinsames Zucken für alles, was keinen oder schlechten Strom hat: So flackert nie das halbe Bild durcheinander. Jedes zählt als Lichtblitz (Effekte.blitzFrei)
	if zuckt and jetzt >= zuckAb and Effekte.blitzFrei(true) then
		zuckBis = jetzt + 0.1
		zuckAb = jetzt + 1.1 + math.random() * 1.2
	end
	zuckt = false
	local zuck = jetzt < zuckBis
	if jetzt >= brandAb then
		brandAb = jetzt + 0.5
		brandVerteilen(auge)
	end
	for _, b in BB.bauten do
		if b.zuege then
			if Rkregung.bauBild(b, jetzt) then b.neuAb = nil end
			for _, g in b.gruppen do g.setzen(g.lage) end
			if not b.zuege then b.klapp = nil end
		end
		if lesen and type(b.leben) == "number" then schaden(b, b.leben) end
		-- Strom: beim EMP aus, nur ab und zu zuckt etwas auf; schwer beschädigt flackert es
		local an = true
		if tot[b.seite] or b.still or Rkfinale.haelt(b.ort.Position) then an, zuckt = zuck, true elseif b.schaden == 2 then an, zuckt = not zuck, true end
		strom(b, an)
		if b.bruchPlan then Rkregung.bruchBild(b) end
		b.weit = (auge - b.ort.Position).Magnitude
		if b.weit < BB.WEIT then
			if b.takt then b.takt(dt, jetzt) end
			if b.hitze then Rkregung.hitze(b, dt) end
			if an and #b.blinker > 0 then
				local hell = (jetzt * (if b.alarmBis and jetzt < b.alarmBis then 1.4 else 0.8) + b.saat) % 1 < 0.5
				if hell ~= b.blinkt then
					b.blinkt = hell
					for _, l in b.blinker do l.Color = if hell then ROT else ROT:Lerp(SCHWARZ, 0.75) end
				end
			end
		end
	end
end

function BB.start()
	Raketenbild.amSchacht = BB.amSchacht
	Raketenbild.ausRohr = BB.schuss
	RunService.Heartbeat:Connect(BB.bild)
end

return BB
