--!strict
-- Baut die Karte „Sperrwerk“ (shared/ZmKarte.luau): Böden, Decken, Wände mit Öffnungen, Treppen, Türen, Lampen. Die Einrichtung der Räume steht in server/ZmRaeume.luau.
-- Jede Wand besteht aus zwei halben Wänden, jede gehört zu einem Raum: So hat jeder Raum sein eigenes Gesicht, und die Wände sind trotzdem dick.
-- Alles Feste meldet sich bei ZmWege an (B.fest), damit Zombies darum herumlaufen und niemand darin steckt.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local Takt = require(RS.Shared.Takt)
local TweenService = game:GetService("TweenService")
local ZK = require(RS.Shared.ZmKarte)
local KB = require(RS.Shared.Kartenbild)
local Weg = require(script.Parent.ZmWege)
local ZR = require(script.Parent.ZmRaeume)
local PULT = require(RS.Shared.ZmWaren).FALLEN_PULT -- hier steht der Schalter einer Falle, von ihrer Mitte aus

local B = {}
B.tueren = {} :: { [string]: Model }
B.sperren = {} :: { BasePart }
B.moebel, B.schattenlos = false, false -- gerade wird eingerichtet; die Einrichtung wirft keinen Schatten
local karte: Instance = nil :: any
local zierde: Instance = nil :: any

type Stil = ZR.Stil
local V = Vector3.new
local D = ZK.WAND
local HOCH = ZK.ETAGE - 0.1 -- Wände enden knapp unter dem nächsten Boden, sonst flimmert die Schwelle

local WINZIG: { [string]: boolean } = { Moebel = true, Zmzier = true, Zmwand = true, Einstieg = true }
local winzig = 0
-- ein Teil. fest: man stößt daran (und Schüsse auch)
local function teil(name: string, groesse: Vector3, ort: CFrame, farbe: Color3, stoff: Enum.Material, fest: boolean, bild: string?, art: string?): BasePart
	local p: BasePart
	Takt.punkt()
	if art == "keil" then
		p = Instance.new("WedgePart")
	else
		local q = Instance.new("Part")
		if art == "rohr" then q.Shape = Enum.PartType.Cylinder elseif art == "kugel" then q.Shape = Enum.PartType.Ball end
		q.TopSurface, q.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p = q
	end
	p.Name = name
	p.Anchored = true
	if WINZIG[name] then
		-- Jedes Zierteil ist um ein Haar anders groß als seine Nachbarn: So liegen nie zwei Flächen genau aufeinander (sonst flimmern sie)
		winzig = (winzig + 5) % 13
		groesse += V(1, 1, 1) * (winzig * 0.006)
	end
	p.Size = groesse
	p.CFrame = ort
	p.Color = farbe
	p.Material = stoff
	if not fest then
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	elseif B.moebel and B.schattenlos then
		p.CastShadow = false -- drinnen: Die Lampen werfen keine Schatten, und der Mond scheint nicht herein
	end
	if bild then KB.auftragen(p, bild) end
	p.Parent = if fest then karte else zierde
	if fest and B.moebel then
		-- fester Kern dieses Teils (Rohre und Schräges etwas kleiner): Darin darf niemand stehen
		local h, o = groesse / 2, ort.Position
		if art == "rohr" then h = V(h.X, h.Y * 0.7, h.Z * 0.7) end
		local a, b, d = ort.RightVector, ort.UpVector, ort.LookVector
		if math.max(math.abs(a.X), math.abs(a.Y), math.abs(a.Z)) > 0.99 and math.max(math.abs(b.X), math.abs(b.Y), math.abs(b.Z)) > 0.99 then
			local x = math.abs(a.X) * h.X + math.abs(b.X) * h.Y + math.abs(d.X) * h.Z
			local y = math.abs(a.Y) * h.X + math.abs(b.Y) * h.Y + math.abs(d.Y) * h.Z
			local z = math.abs(a.Z) * h.X + math.abs(b.Z) * h.Y + math.abs(d.Z) * h.Z
			Weg.block({ o.X - x, o.X + x, o.Z - z, o.Z + z, o.Y - y, o.Y + y })
		end
	end
	return p
end
B.teil = teil
local function kasten(name: string, x0: number, x1: number, z0: number, z1: number, y0: number, y1: number, farbe: Color3, stoff: Enum.Material, fest: boolean, bild: string?): BasePart
	return teil(name, V(x1 - x0, y1 - y0, z1 - z0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), farbe, stoff, fest, bild)
end

-- ---------- Wände ----------
-- Öffnungen in der Wand dieser Fläche: seite 1 = x0, 2 = x1, 3 = z0, 4 = z1; y = Boden des Stockwerks
local function oeffnungen(id: string, r: any, seite: number, y: number): { ZK.Tuer }
	local l = {}
	local quer = seite <= 2
	local wo = if seite == 1 then r.x0 elseif seite == 2 then r.x1 elseif seite == 3 then r.z0 else r.z1
	for _, liste in { ZK.TUEREN, ZK.DURCHGAENGE } do
		for _, t in liste do
			if (t.a == id or t.b == id) and t.quer == quer and math.abs((if quer then t.pos.X else t.pos.Z) - wo) < 0.1 and math.abs(t.pos.Y - y) < 0.1 then table.insert(l, t) end
		end
	end
	table.sort(l, function(a: ZK.Tuer, b: ZK.Tuer): boolean return (if quer then a.pos.Z < b.pos.Z else a.pos.X < b.pos.X) end)
	return l
end
-- Nischen in dieser Wand: Hier ist die halbe Wand wirklich ausgeschnitten, dahinter ist es schwarz. So sieht ein Loch wie ein Loch aus (bis R-4.11 hing nur eine schwarze Platte davor).
-- Der Rand (Zarge, Bretter, Bruchsteine) kommt aus ZR.einstieg
type Loch = { von: number, bis: number, u: number, o: number, nische: boolean }
local function nischen(id: string, seite: number, y: number, hoehe: number): { Loch }
	local l = {}
	for _, e in ZK.EINSTIEGE do
		local m = ZR.nische(e, hoehe)
		if e.raum == id and m and math.abs(e.pos.Y - y) < 0.1 and seite == (if e.blick == -90 then 1 elseif e.blick == 90 then 2 elseif e.blick == 180 then 3 else 4) then
			local w = if seite <= 2 then e.pos.Z else e.pos.X
			table.insert(l, { von = w - m.b / 2, bis = w + m.b / 2, u = y + m.u, o = y + m.o, nische = true })
		end
	end
	return l
end
local SPALT = 0.04 -- so weit steht die Außenseite einer Wand hinter der Kante von Boden und Decke zurück: Lägen beide auf einer Ebene, flimmerten sie
-- eine halbe Wand mit ihren Öffnungen, von y0 bis y1. ecken: Wände im Norden und Süden (Seite 3, 4) enden an denen im Westen und Osten, sonst lägen in jeder Ecke zwei Flächen aufeinander (ohneW, ohneO: dort steht keine)
local function wand(id: string, r: any, seite: number, y0: number, y1: number, s: Stil, name: string?, ohneW: boolean?, ohneO: boolean?)
	local quer = seite <= 2
	local wo = if seite == 1 then r.x0 elseif seite == 2 then r.x1 elseif seite == 3 then r.z0 else r.z1
	local rein = if seite == 1 or seite == 3 then 1 else -1
	local a, b = math.min(wo + rein * SPALT, wo + rein * D), math.max(wo + rein * SPALT, wo + rein * D)
	local von, bis = (if quer then r.z0 else r.x0) + (if quer or ohneW then SPALT else D), (if quer then r.z1 else r.x1) - (if quer or ohneO then SPALT else D)
	-- hier steht etwas an der Wand, das man kaufen kann: Dahinter läuft kein Sockel, er steckte sonst darin
	local belegt: { { number } } = {}
	if s.sockel then
		for _, p in ZK.PLAETZE do
			if p.raum == id and p.wand and math.abs((if quer then p.pos.X else p.pos.Z) - (wo + rein * D)) < 0.1 and math.abs(p.pos.Y - y0) < 0.1 then
				local m, h = if quer then p.pos.Z else p.pos.X, ZK.MASS[p.art].b / 2
				table.insert(belegt, { m - h, m + h })
			end
		end
		table.sort(belegt, function(p: { number }, q: { number }): boolean return p[1] < q[1] end)
	end
	local function flaeche(n: string, p: number, q: number, u: number, o: number, i0: number, i1: number, f: Color3, st: Enum.Material, bild: string?, fest: boolean)
		if quer then kasten(n, i0, i1, p, q, u, o, f, st, fest, bild) else kasten(n, p, q, i0, i1, u, o, f, st, fest, bild) end
	end
	local function voll(p: number, q: number, u: number, o: number)
		if quer then Weg.fest(math.min(wo, wo + rein * D), math.max(wo, wo + rein * D), p, q, u, o, true) else Weg.fest(p, q, math.min(wo, wo + rein * D), math.max(wo, wo + rein * D), u, o, true) end
	end
	local function stueck(p: number, q: number, u: number, o: number)
		if q - p < 0.05 or o - u < 0.05 then return end
		flaeche(name or "Wand", p, q, u, o, a, b, s.wand, s.wandStoff, s.wandBild, true)
		voll(p, q, u, o)
		if s.sockel and u == y0 and o - u > 8 then
			-- Sockel: ein dunkler Streifen am Fuß der Wand, flach davor
			local w = wo + rein * D
			local p0, p1 = math.min(w, w + rein * 0.12), math.max(w, w + rein * 0.12)
			local ab, ende = math.max(p, (if quer then r.z0 else r.x0) + D), math.min(q, (if quer then r.z1 else r.x1) - D)
			local function streifen(i: number, j: number)
				if j - i > 0.4 then flaeche("Sockel", i, j, u, u + s.sockelHoch, p0, p1, s.sockel :: Color3, s.sockelStoff, nil, false) end
			end
			for _, k in belegt do
				if k[2] <= ab or k[1] >= ende then continue end
				streifen(ab, k[1])
				ab = math.max(ab, k[2])
			end
			streifen(ab, ende)
		end
	end
	local auf: { Loch } = nischen(id, seite, y0, y1 - y0)
	for _, t in oeffnungen(id, r, seite, y0) do
		local m = if quer then t.pos.Z else t.pos.X
		table.insert(auf, { von = m - t.breite / 2, bis = m + t.breite / 2, u = y0, o = y0 + t.hoch, nische = false })
	end
	table.sort(auf, function(p: Loch, q: Loch): boolean return p.von < q.von end)
	local ab = von
	for _, l in auf do
		stueck(ab, l.von, y0, y1)
		stueck(l.von, l.bis, y0, l.u)
		stueck(l.von, l.bis, l.o, y1)
		if l.nische then
			local i, j = wo + rein * SPALT, wo + rein * 0.25
			flaeche(name or "Wand", l.von, l.bis, l.u, l.o, math.min(i, j), math.max(i, j), ZR.SCHWARZ, Enum.Material.SmoothPlastic, nil, true)
			voll(l.von, l.bis, y0, y1)
		end
		ab = l.bis
	end
	stueck(ab, bis, y0, y1)
end
local function sperre(x0: number, x1: number, z0: number, z1: number, y0: number, y1: number)
	local p = kasten("Sperre", x0, x1, z0, z1, y0, y1, Color3.new(), Enum.Material.SmoothPlastic, true)
	p.Transparency, p.CanTouch, p.CastShadow = 1, false, false
	p.Parent = workspace:FindFirstChild("Effekte") or karte
	table.insert(B.sperren, p)
end

-- ---------- Lampen ----------
-- Leuchte unter der Decke. client/ZmLicht.luau schaltet nur die in der Nähe des Spielers ein
local function lampe(x: number, y: number, z: number, s: Stil, laengs: boolean)
	local p = kasten("Zmlampe", x - (if laengs then 4 else 0.7), x + (if laengs then 4 else 0.7), z - (if laengs then 0.7 else 4), z + (if laengs then 0.7 else 4), y - 0.5, y - 0.1, s.licht, Enum.Material.Neon, false)
	local l = Instance.new("PointLight")
	l.Color = s.licht
	l.Range = s.weit
	l.Brightness = s.hell
	l.Shadows = false
	l.Enabled = false -- schaltet client/ZmLicht.luau
	l.Parent = p
end
local function lampen(r: any, y: number, s: Stil)
	local bx, bz = r.x1 - r.x0, r.z1 - r.z0
	local nx, nz = math.max(1, math.floor(bx / 34 + 0.5)), math.max(1, math.floor(bz / 34 + 0.5))
	for ix = 1, nx do
		for iz = 1, nz do lampe(r.x0 + (ix - 0.5) / nx * bx, y, r.z0 + (iz - 0.5) / nz * bz, s, bx >= bz) end
	end
end

-- ---------- Räume und Treppen ----------
-- Liegt irgendwo über dieser Fläche ein Raum, dessen Boden auf der Höhe y ist? Dann endet die Decke einen Stud tiefer, sonst flimmern beide Flächen.
-- Bis R-4.11 zählte nur die Mitte: Im Funkraum und im Trainingsraum lag die Decke von unten genau im Boden
local function gedeckt(f: any, y: number): boolean
	for _, r in ZK.RAEUME do
		if r.y == y and f.x1 > r.x0 and f.x0 < r.x1 and f.z1 > r.z0 and f.z0 < r.z1 then return true end
	end
	return false
end
-- Decken stecken ringsum ein Stück in den Wänden und reichen nicht bis an deren Außenseite
local function decke(f: any, u: number, o: number, s: Stil)
	kasten("Decke", f.x0 + 0.1, f.x1 - 0.1, f.z0 + 0.1, f.z1 - 0.1, u, o, s.decke, s.deckeStoff, true)
end
local function raum(id: string, r: ZK.Raum)
	local s = ZR.stil(r.stil)
	local y = r.y
	kasten("Boden", r.x0, r.x1, r.z0, r.z1, y - (if r.ebene == -1 or r.ebene == 0 then 1.9 else 1), y, s.boden, s.bodenStoff, true, s.bodenBild)
	if id == "giess" then
		-- hohe Halle: Der Südteil liegt unter der Galerie
		local oben = { x0 = r.x0, x1 = r.x1, z0 = r.z0, z1 = ZK.RAEUME.galerie.z0 }
		for seite = 1, 4 do wand(id, r, seite, y, y + HOCH, s) end
		for seite = 1, 3 do wand("-", oben, seite, y + ZK.ETAGE - 0.1, y + ZK.ETAGE * 2 - 0.1, s) end
		decke({ x0 = r.x0, x1 = r.x1, z0 = oben.z1 - 0.1, z1 = r.z1 }, y + 16, y + 17, s)
		decke(oben, y + 34, y + (if gedeckt(oben, y + 36) then 35 else 36), s)
		lampen(oben, y + 30, s)
		lampen({ x0 = r.x0, x1 = r.x1, z0 = oben.z1, z1 = r.z1 }, y + 16, s)
		return
	end
	if r.himmel then
		if r.ebene == 0 then
			-- Hof: zwei Hauswände, zwei hohe Mauern
			wand(id, r, 1, y, y + 15, s)
			wand(id, r, 3, y, y + 15, s)
			wand(id, r, 2, y, y + 36, s)
			wand(id, r, 4, y, y + 36, s)
			sperre(r.x0 - 1, r.x0 + 1, r.z0, r.z1, y + 15, y + 70)
			sperre(r.x0, r.x1, r.z0 - 1, r.z0 + 1, y + 15, y + 70)
		else
			-- Dach: Brüstung, darauf ein Zaun, darüber eine unsichtbare Sperre. Wo ein freier Durchgang zum Nachbardach führt, ist die ganze Seite offen
			local offen = { false, false, false, false }
			for seite = 1, 4 do
				for _, t in oeffnungen(id, r, seite, y) do if t.art == "frei" then offen[seite] = true end end
			end
			for seite = 1, 4 do
				if offen[seite] then continue end
				wand(id, r, seite, y, y + 3.4, s, "Bruestung", offen[1], offen[2])
				ZR.zaun(B, id, r, seite, oeffnungen(id, r, seite, y))
				local a, b = (if seite == 1 then r.x0 else r.x1) - 0.5, (if seite == 3 then r.z0 else r.z1) - 0.5
				if seite <= 2 then sperre(a, a + 1, r.z0, r.z1, y + 10, y + 60) else sperre(r.x0, r.x1, b, b + 1, y + 10, y + 60) end
			end
		end
		return
	end
	for seite = 1, 4 do
		if id == "galerie" and seite == 3 then
			ZR.gelaender(B, r.x0 + D, r.x1 - D, r.z0, y)
			Weg.fest(r.x0, r.x1, r.z0, r.z0 + 0.6, y, y + 3.6)
		else
			wand(id, r, seite, y, y + HOCH, s)
		end
	end
	local oben = r.ebene >= 0 and not gedeckt(r, y + ZK.ETAGE)
	decke(r, y + 16, y + (if oben then 18 else 17), s)
	lampen(r, y + 16, s)
end
local function treppe(id: string, t: ZK.Treppe)
	local s = ZR.stil("treppe")
	local P, L = ZK.podest(t), ZK.RAMPE
	kasten("Boden", t.x0, t.x1, t.z0, t.z1, t.unten - (if t.unten <= 0 then 1.9 else 1), t.unten, s.boden, s.bodenStoff, true, s.bodenBild)
	for seite = 1, 4 do
		wand(id, t, seite, t.unten, t.unten + HOCH, s)
		wand(id, t, seite, t.oben, t.oben + (if t.oben == 36 then 14 else HOCH), s)
	end
	-- die Schräge und das obere Podest sind massiv
	local mx = (t.x0 + t.x1) / 2
	local ab = if t.auf > 0 then t.z0 + P else t.z1 - P -- hier fängt sie unten an
	local hoch = t.oben - t.unten
	-- Ein Keil steigt nach hinten (+z) an; die andere Richtung ist um 180 Grad gedreht
	teil("Rampe", V(t.x1 - t.x0 - 2 * D, hoch, L), CFrame.new(mx, t.unten + hoch / 2, ab + t.auf * L / 2) * CFrame.Angles(0, if t.auf > 0 then 0 else math.pi, 0), s.boden, s.bodenStoff, true, s.bodenBild, "keil")
	local p0, p1 = if t.auf > 0 then t.z1 - P else t.z0, if t.auf > 0 then t.z1 else t.z0 + P
	kasten("Boden", t.x0, t.x1, p0, p1, t.unten, t.oben, s.boden, s.bodenStoff, true, s.bodenBild)
	-- Stufenkanten: flache helle Leisten auf der Schräge
	local neig = math.atan2(hoch, L) * -t.auf
	for i = 0, 11 do
		local k = (i + 0.5) / 12
		teil("Stufe", V(t.x1 - t.x0 - 2 * D, 0.12, 0.5), CFrame.new(mx, t.unten + hoch * k + 0.05, ab + t.auf * L * k) * CFrame.Angles(neig, 0, 0), s.kante, Enum.Material.Metal, false)
	end
	ZR.handlauf(B, t, ab)
	-- Decke, wo kein Raum darüber liegt
	if t.oben == 18 then decke(t, 34, if gedeckt(t, 36) then 35 else 36, s) end
	if t.oben == 36 then decke(t, 50, 51, s) end
	lampe(mx, t.unten + 15, ab - t.auf * P / 2, s, true)
	lampe(mx, t.oben + (if t.oben == 36 then 13 else 16), ab + t.auf * (L + P / 2), s, true)
end

-- ---------- Türen ----------
local function rahmen(t: ZK.Tuer)
	-- Zarge um jede Öffnung: zwei Pfosten und ein Sturz, ein wenig dicker als die Wand
	local f = ZR.RAHMEN[t.art] or ZR.RAHMEN.frei
	local w, h = t.breite / 2, t.hoch
	local cf = CFrame.new(t.pos) * CFrame.Angles(0, if t.quer then math.pi / 2 else 0, 0)
	for _, s in { -1, 1 } do teil("Rahmen", V(0.7, h, 2.5), cf * CFrame.new(s * (w - 0.1), h / 2, 0), f, Enum.Material.Metal, false) end
	teil("Rahmen", V(t.breite + 1.2, 0.8, 2.62), cf * CFrame.new(0, h - 0.1, 0), f, Enum.Material.Metal, false)
end
local function tuer(t: ZK.Tuer)
	local m = Instance.new("Model")
	m.Name = "Tuer_" .. t.id
	m:SetAttribute("Tuer", t.id)
	m:SetAttribute("Preis", t.preis)
	m:SetAttribute("Raum", t.nach)
	local cf = CFrame.new(t.pos) * CFrame.Angles(0, if t.quer then math.pi / 2 else 0, 0)
	ZR.tuer(m, t, cf)
	m.Parent = karte
	B.tueren[t.id] = m
	local b, d = t.breite / 2, 0.9
	local k = if t.quer then Weg.fest(t.pos.X - d, t.pos.X + d, t.pos.Z - b, t.pos.Z + b, t.pos.Y, t.pos.Y + t.hoch, true) else Weg.fest(t.pos.X - b, t.pos.X + b, t.pos.Z - d, t.pos.Z + d, t.pos.Y, t.pos.Y + t.hoch, true)
	B.kasten[t.id] = k
end
B.kasten = {} :: { [string]: any }

-- Baut alles in eltern (das Modell „Karte“). Gibt die Türen zurück
function B.bauen(eltern: Instance): { tueren: { [string]: Model } }
	karte = eltern
	local z = eltern:FindFirstChild("Zierde")
	if not z then
		z = Instance.new("Model")
		z.Name = "Zierde"
		z.Parent = eltern
	end
	zierde = z :: Instance
	B.tueren, B.sperren, B.kasten = {}, {}, {}
	Weg.beginn()
	winzig = 0
	for id, r in ZK.RAEUME do raum(id, r) end
	for id, t in ZK.TREPPEN do treppe(id, t) end
	for _, t in ZK.DURCHGAENGE do rahmen(t) end
	for _, t in ZK.TUEREN do
		rahmen(t)
		tuer(t)
	end
	-- Rasen ringsum bis zur Landschaft
	local s = ZR.stil("hof")
	local X, Z = ZK.B / 2, ZK.T / 2
	local W = 300
	for _, k in { { -X - W, X + W, -Z - W, -Z }, { -X - W, X + W, Z, Z + W }, { -X - W, -X, -Z, Z }, { X, X + W, -Z, Z } } do kasten("Boden", k[1], k[2], k[3], k[4], -4, -0.05, s.boden, s.bodenStoff, true, s.bodenBild) end
	-- … und neben den Flügeln, wo im Erdgeschoss kein Raum steht
	local halb = ZK.RAEUME.saege.x1
	for _, e in { -1, 1 } do kasten("Boden", math.min(e * X, -e * halb), math.max(e * X, -e * halb), -Z, ZK.RAEUME.saege.z0, -4, -0.05, s.boden, s.bodenStoff, true, s.bodenBild) end
	ZR.ferne(B)
	-- Plätze für alles, was man kaufen kann, bleiben frei; was fest ist, steht den Zombies im Weg
	for _, p in ZK.PLAETZE do
		local m = ZK.MASS[p.art]
		if m.fest then
			local cf = CFrame.new(p.pos) * CFrame.Angles(0, math.rad(p.blick), 0)
			local c = if p.wand then cf * CFrame.new(0, 0, -m.t / 2) else cf
			local quer = math.abs(p.blick) == 90
			local bx, bz = (if quer then m.t else m.b) / 2, (if quer then m.b else m.t) / 2
			Weg.fest(c.X - bx, c.X + bx, c.Z - bz, c.Z + bz, p.pos.Y, p.pos.Y + m.h)
		elseif p.art == "bahn" then
			-- die vier Pfosten der Schnellbahn (ZmMoebel): dazwischen läuft man durch
			for i = 0, 3 do
				local a = i * math.pi / 2 + math.pi / 4
				local px, pz = p.pos.X + math.cos(a) * 4.2, p.pos.Z + math.sin(a) * 4.2
				Weg.fest(px - 0.35, px + 0.35, pz - 0.35, pz + 0.35, p.pos.Y, p.pos.Y + 9.4)
			end
		elseif p.art == "falle" then
			local c = p.pos + CFrame.Angles(0, math.rad(p.blick), 0):VectorToWorldSpace(PULT) -- das Schaltpult an der Ecke
			Weg.fest(c.X - 0.5, c.X + 0.5, c.Z - 0.5, c.Z + 0.5, p.pos.Y, p.pos.Y + 3.6)
		end
	end
	B.moebel = true
	ZR.einrichten(B, Weg)
	B.moebel, B.schattenlos = false, false
	ZR.wandschmuck(B)
	ZR.bodenbild(B)
	Weg.fertig()
	return { tueren = B.tueren }
end
-- Tür weg, Weg frei. false = gibt es nicht oder ist schon offen
function B.oeffnen(id: string): boolean
	if not Weg.oeffnen(id) then return false end
	local k = B.kasten[id]
	if k then Weg.entfernen(k) end
	B.kasten[id] = nil
	local m = B.tueren[id]
	B.tueren[id] = nil
	if m then
		m:SetAttribute("Auf", true)
		local t = ZK.TUER[id]
		-- Tore und Gitter fahren hoch in den Sturz, Schutt sackt in den Boden. Durchgehen kann man sofort
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
				TweenService:Create(p, TweenInfo.new(0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = p.CFrame + V(0, if t.art == "schutt" then -t.hoch - 1 else t.hoch, 0), Transparency = 1 }):Play()
			end
		end
		os.spaeter(1, function() m:Destroy() end)
	end
	return true
end
function B.aus()
	for _, p in B.sperren do p:Destroy() end
	B.tueren, B.sperren, B.kasten = {}, {}, {}
	Weg.aus()
end

return B
