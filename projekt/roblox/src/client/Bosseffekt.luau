--!strict
-- Funken, Staub, Dampf, Licht und Geschosse der Bosse. Alles kommt aus kleinen Vorräten; auf „Niedrig“ fliegt weniger.
-- Geschosse sind nur Bild: Getroffen wird, wer in der Warnfläche steht, und das entscheidet der Server (Bosse.luau).
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local Form = require(RS.Shared.Form)
local W = require(RS.Shared.BossWerk)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Bosston = require(script.Parent.Bosston)

local E = {}
local X = Effekte.bausteine
local rgb = Color3.fromRGB
local WEG = CFrame.new(0, -600, 0)

-- ---------- Teilchen ----------
local funkenOrt = X.reihum(8, function(): Part
	local p = X.teil("BossFunken")
	p.Transparency = 1
	local s = X.strahler(p, "Funken", X.SCHEIN, 0.55, 46, 38, X.zahl(0.5, 0.14), X.zahl(0, 0.1, 1), Color3.new(1, 1, 1), 1)
	X.striche(s, 2.4)
	s.Drag = 1.2
	s.Acceleration = Vector3.new(0, -60, 0)
	p.Parent = X.ordner()
	return p
end, X.da)
-- Funken in eine Richtung (Säge an der Wand, Räder drehen durch)
function E.funken(pos: Vector3, dir: Vector3, n: number, farbe: Color3?)
	local p = funkenOrt()
	p.CFrame = CFrame.lookAt(pos, pos + dir + Vector3.new(0, 0.001, 0)) * CFrame.Angles(-math.pi / 2, 0, 0)
	local s = p:FindFirstChild("Funken") :: ParticleEmitter
	s.Color = if farbe then ColorSequence.new(Color3.new(1, 1, 1), farbe) else ColorSequence.new(rgb(255, 240, 196), rgb(255, 138, 48))
	s:Emit(X.menge(n))
end

local rauchOrt = X.reihum(8, function(): Part
	local p = X.teil("BossRauch")
	p.Transparency = 1
	local r = X.strahler(p, "Rauch", X.RAUCH, 1.3, 9, 60, X.zahl(1.6, 4, 5.5), X.zahl(0.35, 0.6, 1), rgb(170, 156, 138), 0)
	r.Drag = 3
	r.Acceleration = Vector3.new(0, 3, 0)
	r.RotSpeed = NumberRange.new(-40, 40)
	p.Parent = X.ordner()
	return p
end, X.da)
local function rauch(cf: CFrame, n: number, farbe: Color3, gross: number, tempo: number, streu: number)
	local p = rauchOrt()
	p.CFrame = cf
	local r = p:FindFirstChild("Rauch") :: ParticleEmitter
	r.Color = ColorSequence.new(farbe)
	r.Size = X.zahl(gross * 0.4, gross, gross * 1.35)
	r.Speed = NumberRange.new(tempo * 0.4, tempo)
	r.SpreadAngle = Vector2.new(streu, streu)
	r:Emit(X.menge(n))
end
-- Staub, der flach nach allen Seiten wegrollt
function E.staub(pos: Vector3, r: number, n: number?)
	rauch(CFrame.new(pos + Vector3.new(0, 0.5, 0)), n or 8, rgb(170, 156, 138), math.clamp(r * 0.42, 1.2, 5), r * 1.6, 88)
end
function E.dampf(pos: Vector3, dir: Vector3, n: number, gross: number?, farbe: Color3?)
	rauch(CFrame.lookAt(pos, pos + dir + Vector3.new(0, 0.001, 0)) * CFrame.Angles(-math.pi / 2, 0, 0), n, farbe or rgb(226, 230, 236), gross or 1.8, 13, 16)
end

-- Flammen: glühende Ballen, die hinausfliegen, dabei wachsen, dunkler werden und verschwinden. Es sind Teile, keine Teilchen: Man sieht das Feuer auf jeder Grafikstufe
type Flamme = { t: Part, p: Vector3, v: Vector3, ab: number, leben: number, gross: number }
local flammen: { Flamme } = {}
local flammeNr = 0
E.FLAMMEN = { 18, 34, 52 } -- so viele höchstens, je Grafikstufe
local F1, F2, F3, F4 = rgb(255, 244, 190), rgb(255, 178, 52), rgb(244, 84, 24), rgb(96, 40, 34)
function E.flamme(pos: Vector3, v: Vector3, leben: number, gross: number)
	flammeNr = flammeNr % E.FLAMMEN[math.clamp(Leistung.stufe, 1, 3)] + 1
	local f = flammen[flammeNr]
	if not f or not f.t.Parent then
		local t = X.teil("BossFlamme", Enum.PartType.Ball, W.NEON)
		t.Parent = X.ordner()
		f = { t = t, p = pos, v = v, ab = 0, leben = 0, gross = 0 }
		flammen[flammeNr] = f
	end
	f.p, f.v, f.ab, f.leben, f.gross = pos, v, os.clock(), leben, gross
end
-- Feuerstrahl für dieses Bild: von pos in Richtung dir, weit Studs. jeSek = wie viele Ballen
function E.strahl(pos: Vector3, dir: Vector3, weit: number, dt: number, jeSek: number, streu: number)
	local n = jeSek * dt * (if Leistung.stufe <= 1 then 0.45 elseif Leistung.stufe == 2 then 0.7 else 1)
	for _ = 1, math.floor(n + math.random()) do
		local quer = Vector3.new(math.random() - 0.5, (math.random() - 0.5) * 0.5, math.random() - 0.5) * 2 * streu
		local leben = 0.42 + math.random() * 0.14
		E.flamme(pos + dir * math.random() * 1.5, (dir + quer).Unit * weit / leben * (1.0 + math.random() * 0.35), leben, 3.0 + math.random() * 2.0)
	end
end
local function flammenBild(jetzt: number, dt: number)
	for _, f in flammen do
		if f.leben > 0 then
			local u = (jetzt - f.ab) / f.leben
			if u >= 1 then
				f.leben = 0
				f.t.CFrame = WEG
			else
				f.p += f.v * dt
				f.v = f.v * math.max(0, 1 - 1.4 * dt) + Vector3.new(0, 9 * dt, 0)
				local g = f.gross * (0.3 + 0.7 * math.sqrt(u))
				f.t.Size = Vector3.new(g, g, g)
				f.t.CFrame = CFrame.new(f.p)
				f.t.Color = if u < 0.25 then F1:Lerp(F2, u * 4) elseif u < 0.65 then F2:Lerp(F3, (u - 0.25) / 0.4) else F3:Lerp(F4, (u - 0.65) / 0.35)
				f.t.Transparency = 0.08 + 0.85 * math.clamp((u - 0.55) / 0.45, 0, 1)
			end
		end
	end
end

-- Schwerer Einschlag: Staubring, Ring am Boden, das Bild wackelt je nach Nähe
function E.einschlag(pos: Vector3, r: number, stark: number)
	Effekte.ring(pos + Vector3.new(0, 0.2, 0), rgb(255, 226, 184), r * 1.15, 0.42)
	E.staub(pos, r, 14)
	E.funken(pos + Vector3.new(0, 0.4, 0), Vector3.yAxis, 14 * stark)
	E.beben(pos, stark)
end
function E.beben(pos: Vector3, stark: number)
	local cam = workspace.CurrentCamera
	local nah = if cam then math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / 90, 0, 1) else 0
	Effekte.beben = math.max(Effekte.beben, math.min(0.8, nah * nah * stark))
end

-- Höchstens zwei Lichter für alle Bosse zusammen: 1 = Kern, 2 = was gerade geschieht. Auf „Niedrig“ keines
local lichter: { { p: Part, l: PointLight, bis: number, stark: number, dauer: number } } = {}
function E.licht(nr: number, pos: Vector3, farbe: Color3, stark: number, dauer: number, weit: number?)
	if Leistung.stufe <= 1 then return end
	local x = lichter[nr]
	if not x or not x.p.Parent then
		local p = X.teil("BossLicht")
		p.Transparency = 1
		local l = Instance.new("PointLight")
		l.Shadows = false
		l.Parent = p
		p.Parent = X.ordner()
		x = { p = p, l = l, bis = 0, stark = 0, dauer = 1 }
		lichter[nr] = x
	end
	x.p.CFrame = CFrame.new(pos)
	x.l.Color, x.l.Range, x.l.Brightness = farbe, weit or 18, stark
	x.l.Enabled = true
	x.bis, x.stark, x.dauer = os.clock() + dauer, stark, dauer
end
function E.lichtZahl(): number return #lichter end

-- ---------- Geschosse ----------
type Stueck = { t: BasePart, cf: CFrame }
type Geschoss = { art: string, l: { Stueck }, benutzt: boolean }
type Flug = { g: Geschoss, von: Vector3, nach: Vector3, ab: number, sek: number, zurueck: boolean, warten: number, start: Vector3, dreh: number, boss: any, i: number, lebt: boolean, gelandet: boolean }
local vorrat: { [string]: { Geschoss } } = {}
local fluege: { Flug } = {}
E.fluege = fluege
E.GRENZE = { brocken = 12, blatt = 3, biene = 8, stachel = 8, glut = 12 } :: { [string]: number }

local function stueck(l: { Stueck }, art: string, g: Vector3, cf: CFrame, f: Color3, m: Enum.Material)
	local t: BasePart
	if art == "kegel" then
		local q = X.teil("Geschoss")
		q.Size = g
		Form.netz(q, "kegel")
		t = q
	else
		local q = X.teil("Geschoss", if art == "walze" then Enum.PartType.Cylinder elseif art == "kugel" then Enum.PartType.Ball else nil)
		q.Size = g
		t = q
	end
	t.Color, t.Material = f, m
	t.CFrame = WEG
	t.Parent = X.ordner()
	table.insert(l, { t = t, cf = cf } :: Stueck)
end
local STEHT = CFrame.Angles(0, 0, math.pi / 2)
local BAUEN: { [string]: (l: { Stueck }) -> () } = {
	brocken = function(l)
		stueck(l, "block", Vector3.new(2.2, 1.8, 2.0), CFrame.new(), W.ROST, W.ROSTIG)
		stueck(l, "block", Vector3.new(1.4, 2.5, 1.3), CFrame.new(0.4, 0, 0.3) * CFrame.Angles(0.5, 0.4, 0.3), W.EISEN, W.METALL)
		stueck(l, "walze", Vector3.new(2.9, 0.5, 0.5), CFrame.new(-0.3, 0.4, 0) * CFrame.Angles(0.2, 0.7, 0.5), W.KUPFER, W.METALL)
	end,
	blatt = function(l)
		stueck(l, "walze", Vector3.new(0.24, 2.7, 2.7), STEHT, W.STAHL, W.METALL)
		for i = 0, 2 do stueck(l, "block", Vector3.new(2.25, 0.18 + i * 0.03, 2.25), CFrame.Angles(0, i * math.pi / 6, 0), rgb(214, 220, 228), W.METALL) end
		stueck(l, "walze", Vector3.new(0.4, 1.1, 1.1), STEHT, rgb(255, 120, 40), W.NEON)
	end,
	biene = function(l)
		stueck(l, "kugel", Vector3.new(1.2, 1.2, 1.2), CFrame.new(), rgb(250, 196, 36), W.LACK)
		stueck(l, "walze", Vector3.new(0.4, 1.28, 1.28), CFrame.Angles(0, math.pi / 2, 0), rgb(34, 34, 40), W.LACK)
		stueck(l, "block", Vector3.new(2.6, 0.08, 0.6), CFrame.new(0, 0.6, 0.1), rgb(190, 226, 240), W.GLAS)
		stueck(l, "kegel", Vector3.new(0.5, 1.0, 0.5), CFrame.new(0, 0, -0.95) * CFrame.Angles(-math.pi / 2, 0, 0), W.STAHL, W.METALL)
	end,
	stachel = function(l)
		stueck(l, "kegel", Vector3.new(0.7, 3, 0.7), CFrame.Angles(-math.pi / 2, 0, 0), W.STAHL, W.METALL)
		stueck(l, "walze", Vector3.new(0.5, 0.9, 0.9), CFrame.new(0, 0, 1.4) * CFrame.Angles(0, math.pi / 2, 0), rgb(255, 170, 40), W.NEON)
	end,
	-- glühender Klumpen aus dem Ofen (und aus dem Rachen des Drachen)
	glut = function(l)
		stueck(l, "kugel", Vector3.new(1.9, 1.9, 1.9), CFrame.new(), rgb(255, 168, 48), W.NEON)
		stueck(l, "block", Vector3.new(1.5, 1.5, 1.5), CFrame.Angles(0.6, 0.4, 0.2), rgb(72, 44, 40), W.ROSTIG)
		stueck(l, "block", Vector3.new(1.4, 1.4, 1.4), CFrame.Angles(0.1, 0.9, 0.8), rgb(58, 38, 38), W.ROSTIG)
	end,
}
E.BAUEN = BAUEN

local function geschoss(art: string): Geschoss?
	local v = vorrat[art]
	if not v then
		v = {}
		vorrat[art] = v
	end
	for i = #v, 1, -1 do
		if not v[i].l[1] or not v[i].l[1].t.Parent then table.remove(v, i) end
	end
	for _, g in v do
		if not g.benutzt then
			g.benutzt = true
			return g
		end
	end
	if #v >= (E.GRENZE[art] or 8) then return nil end
	local g: Geschoss = { art = art, l = {}, benutzt = true }
	BAUEN[art](g.l)
	table.insert(v, g)
	return g
end
local function zeigen(g: Geschoss, cf: CFrame)
	for _, s in g.l do s.t.CFrame = cf * s.cf end
end

function E.geschoss(e: any)
	if type(e) ~= "table" or typeof(e.von) ~= "Vector3" or typeof(e.nach) ~= "Vector3" or not BAUEN[e.art] then return end
	local g = geschoss(e.art)
	if not g then return end
	local warten, sek = math.clamp(tonumber(e.warten) or 0, 0, 5), math.clamp(tonumber(e.sek) or 1, 0.05, 5)
	local start: Vector3 = e.von
	if e.art == "brocken" then
		-- liegt erst irgendwo neben dem Boss und wird hochgezogen
		local w = (tonumber(e.i) or 0) * 2.4
		local karte = workspace:FindFirstChild("Karte")
		start = Vector3.new(e.von.X + math.cos(w) * 7, if e.von.Y - 12.5 < 0.5 and not (karte and karte:GetAttribute("Ebenen")) then 0.5 else e.von.Y - 12.5, e.von.Z + math.sin(w) * 7)
	end
	table.insert(fluege, { g = g, von = e.von, nach = e.nach, ab = os.clock() + warten, sek = sek, zurueck = e.zurueck == true, warten = warten, start = start, dreh = math.random() * 6, boss = e.nr, i = tonumber(e.i) or 0, lebt = e.lebt == true, gelandet = false })
end
function E.geschosseWeg(boss: any)
	for i = #fluege, 1, -1 do
		if boss == nil or fluege[i].boss == boss then
			zeigen(fluege[i].g, WEG)
			fluege[i].g.benutzt = false
			table.remove(fluege, i)
		end
	end
end

local function weich(u: number): number return u * u * (3 - 2 * u) end
E.weich = weich
local function fliegen(f: Flug, jetzt: number, dt: number): boolean -- wahr: zu Ende
	local u = (jetzt - f.ab) / f.sek
	local art = f.g.art
	f.dreh += dt * (if art == "blatt" then 26 elseif art == "brocken" then 3.4 elseif art == "glut" then 5 else 0)
	if u < 0 then
		if art == "brocken" and f.warten > 0 then
			-- schwebt hoch und sammelt sich über dem Magneten, jeder an seinem Platz im Kranz
			local h = weich(math.clamp(1 + (jetzt - f.ab) / f.warten, 0, 1))
			local w = f.i * 0.785 + jetzt * 1.2
			local oben = f.von + Vector3.new(math.cos(w) * 3.4, math.sin(jetzt * 3 + f.i) * 0.4, math.sin(w) * 3.4)
			zeigen(f.g, CFrame.new(f.start:Lerp(oben, h)) * CFrame.Angles(f.dreh, f.dreh * 0.7, 0))
			f.nach = f.nach
		end
		return false
	end
	if art == "brocken" then
		local w = f.i * 0.785 + f.ab * 1.2
		local ab = f.von + Vector3.new(math.cos(w) * 3.4, 0, math.sin(w) * 3.4)
		local v = math.min(1, u)
		local p = ab:Lerp(f.nach + Vector3.new(0, 0.9, 0), v)
		zeigen(f.g, CFrame.new(p + Vector3.new(0, math.sin(v * math.pi) * 5 * (1 - v * 0.6), 0)) * CFrame.Angles(f.dreh * 2, f.dreh, f.dreh))
	elseif art == "blatt" then
		local v = if u <= 1 then u else math.max(0, 2 - u)
		local s = v -- der Server rechnet gleichmäßig, das Bild also auch
		zeigen(f.g, CFrame.lookAt(f.von:Lerp(f.nach, s), f.nach + Vector3.new(0, 0.01, 0)) * CFrame.Angles(0, f.dreh, 0))
		if math.random() < dt * 14 then E.funken(f.von:Lerp(f.nach, s) - Vector3.new(0, 1.2, 0), Vector3.yAxis, 2) end
		return u >= (if f.zurueck then 2 else 1)
	elseif art == "glut" then
		-- im Bogen; hinter ihm bleibt eine Spur aus Flammen
		local v = math.min(1, u)
		local hoch = if f.von.Y - f.nach.Y > 14 then 1 else 7
		local p = f.von:Lerp(f.nach + Vector3.new(0, 0.6, 0), v) + Vector3.new(0, math.sin(v * math.pi) * hoch, 0)
		zeigen(f.g, CFrame.new(p) * CFrame.Angles(f.dreh, f.dreh * 0.6, 0))
		if u < 1 and math.random() < dt * 26 then E.flamme(p, Vector3.new(0, 1, 0), 0.4, 1.7) end
	else
		local v = math.min(1, u)
		local p = f.von:Lerp(f.nach, v)
		if art == "biene" then p += Vector3.new(0, math.sin(jetzt * 22 + f.i) * 0.16, 0) end
		if (f.nach - f.von).Magnitude > 0.1 then zeigen(f.g, CFrame.lookAt(p, p + (f.nach - f.von)) * CFrame.Angles(0, 0, if art == "biene" then math.sin(jetzt * 14 + f.i) * 0.35 else 0)) end
	end
	if u >= 1 and not f.gelandet then
		f.gelandet = true
		if art == "glut" then
			for i = 0, 5 do E.flamme(f.nach + Vector3.new(0, 0.6, 0), Vector3.new(math.cos(i * 1.05) * 9, 5, math.sin(i * 1.05) * 9), 0.45, 2.6) end
			E.funken(f.nach + Vector3.new(0, 0.3, 0), Vector3.yAxis, 10)
			E.beben(f.nach, 0.35)
			Bosston.klang("glut", f.nach)
		elseif art == "biene" then
			E.funken(f.nach, (f.von - f.nach).Unit, 5)
		else
			Effekte.ring(f.nach + Vector3.new(0, 0.2, 0), rgb(255, 214, 160), if art == "brocken" then 7 else 5.5, 0.34)
			E.staub(f.nach, if art == "brocken" then 5 else 3.4, 7)
			E.funken(f.nach + Vector3.new(0, 0.3, 0), Vector3.yAxis, 8)
			E.beben(f.nach, 0.4)
			Bosston.klang("klein", f.nach, if art == "brocken" then 1 else 0.7, if art == "brocken" then 0.9 else 1.3)
		end
	end
	-- Brocken und Stachel bleiben kurz liegen
	return u >= 1 + (if art == "biene" or art == "glut" then 0 else 0.5) / f.sek
end

function E.bild(dt: number, jetzt: number)
	flammenBild(jetzt, dt)
	for i = #fluege, 1, -1 do
		local f = fluege[i]
		if fliegen(f, jetzt, dt) then
			zeigen(f.g, WEG)
			f.g.benutzt = false
			table.remove(fluege, i)
		end
	end
	for _, x in lichter do
		if x.bis > 0 then
			local rest = math.clamp((x.bis - jetzt) / x.dauer, 0, 1)
			x.l.Brightness = x.stark * rest
			if rest == 0 then
				x.bis = 0
				x.l.Enabled = false
			end
		end
	end
end

return E
