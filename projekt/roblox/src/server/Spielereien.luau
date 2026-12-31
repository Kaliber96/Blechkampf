--!strict
--!native
-- Kleine Spielereien aufhängen (Formen: shared/Spielerei.luau, Bewegung und Ton: client/Spielereibild.luau) und das Benutzen prüfen.
-- Nach dem Bauen der Karte sucht dieses Modul selbst freie Wandstellen: Wand im Rücken, davor nichts, Boden davor begehbar und zu Fuß erreichbar, Abstand
-- untereinander und zu Kaufstellen, Türen und Basen. Nichts hängt von festen Koordinaten ab: Kommt ein Raum oder ein Haus dazu, sucht es dort mit.
-- Eigener fester Zufall je Karte: gleiche Karte = gleiche Plätze, und am Aufbau der Karte ändert sich keine Zahl.
-- In der Welt steht je Ding nur ein flaches Brett (nicht fest, kein Strahl trifft es). Alles andere zeichnet jeder Rechner selbst.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local RS = game:GetService("ReplicatedStorage")
local S = require(RS.Shared.Spielerei)
local D: any = require(RS.Shared.Daten)
local Netz = require(RS.Shared.Netz)
local ZK: any = require(RS.Shared.ZmKarte)
local RD: any = require(RS.Shared.RaketenDaten)
local HM = require(RS.Shared.Hallenmass)
local ZmWege = require(script.Parent.ZmWege)
local RF = require(RS.Shared.RkFeld)
local RkWege = require(script.Parent.RkWege)
local RkAlle = require(RS.Shared.RkAlle)
local Regelwerk = require(script.Parent.Rundenregeln)
local Raum = require(script.Parent.Raum)
local SP = {}

local abs, max, min, floor = math.abs, math.max, math.min, math.floor

SP.LOBBY = 100 -- die Dinge der Lobby zählen ab hier
SP.VORN = 3 -- so weit ist die Luft vor dem Ding frei
SP.LUFT = 0.35 -- so viel bleibt ringsum frei
SP.KANTE = 0.6 -- so weit bleibt es von der Kante der Wand weg
SP.ZAHL = { klein = 10, gross = 12, zm = 14, rk = 10, lobby = 8 }
SP.WENIG = 8 -- so viele sollen es überall mindestens sein (dafür dürfen sie enger hängen)
SP.ABSTAND, SP.ENG = 15, 9
SP.HAPPEN = 0.003 -- so lange sucht es höchstens am Stück (Sekunden), wenn die Karte im laufenden Betrieb gebaut wird
SP.STUFEN = { 0, 0.6, 1.2, -0.6, 1.8, 2.4, 3 }
SP.HUB, SP.HUB_BODEN = 3, 1.5
SP.HAENGT = 0.1 -- höchstens so viel Luft zwischen Wand und Brett

type Stelle = { b: CFrame, art: string, farbe: number }
type Ort = {
	name: string, welt: string, mitte: Vector3, w: number, h: number, zahl: number, ab: number,
	boden: (p: Vector3) -> number?, -- Boden vor der Wand
	frei: (p: Vector3) -> boolean, -- kann hier jemand stehen, der auch wieder wegkommt?
	meiden: { { any } }, -- Punkt, Abstand
	da: () -> boolean,
}
type Block = { x: number, y: number, z: number, r: Vector3, u: Vector3, l: Vector3, a: number, b: number, c: number, nr: number, ball: boolean }
type Seite = { b: CFrame, lang: number, unten: number, oben: number, aussen: boolean, d: Block }

local EGAL: { [string]: boolean } = { Lichthof = true, PortalStrahl = true, Luft = true, Horizontglut = true, Fuge = true, Boden = true, Sperre = true, Grenze = true, Himmel = true }
local ZELLE = 8
local STAND = { { 1.7, 0 }, { 3.2, 0 }, { 2.4, 1 }, { 2.4, -1 } } -- hier muss man davor stehen können (vor der Wand, seitlich)
local plaetze: { [string]: { Stelle } } = {}
SP.stand = { flaechen = 0, geprueft = 0, zahl = 0, sek = 0, laengste = 0 }

-- Ein kleiner Zufall, der niemand anderem eine Zahl wegnimmt
local function wuerfel(saat: number): () -> number
	local s = saat % 2147483647
	if s <= 0 then s += 2147483646 end
	return function(): number
		s = s * 48271 % 2147483647
		return (s - 1) / 2147483646
	end
end
local function saat(name: string): number
	local s = 7
	for i = 1, #name do s = (s * 31 + string.byte(name, i)) % 2147483647 end
	return s * 7 + 11
end
local function mischen<T>(l: { T }, z: () -> number)
	for i = #l, 2, -1 do
		local j = floor(z() * i) + 1
		l[i], l[j] = l[j], l[i]
	end
end

-- alle: die Teile der Karte (samt der Zierde, die vielleicht erst später ankommt)
local function suchen(o: Ort, alle: { Instance }, sanft: boolean): { Stelle }?
	local beginn = os.clock()
	local seit = beginn
	local laengste = 0
	-- Nach jedem Häppchen Luft holen; false = die Karte ist schon wieder weg
	local function weiter(): boolean
		local jetzt = os.clock()
		if not sanft or jetzt - seit < SP.HAPPEN then return true end
		laengste = max(laengste, jetzt - seit)
		task.wait()
		seit = os.clock()
		return o.da()
	end
	local z = wuerfel(saat(o.name))
	local raster: { [number]: { Block } } = {}
	local seiten: { Seite } = {}
	for i, t in alle do
		if i % 40 == 0 and not weiter() then return nil end
		if not t:IsA("BasePart") or EGAL[t.Name] then continue end
		local gesprueht = t:GetAttribute("Graffiti") ~= nil -- durchsichtiger Träger, den jeder Rechner selbst bemalt: Auch dort hängt nichts
		if t.Transparency > 0.97 and not t.CanCollide and not gesprueht then continue end
		local g, cf = t.Size / 2 + Vector3.new(0, 0, if gesprueht then 0.1 else 0), t.CFrame
		local p, r, u, l = cf.Position, cf.RightVector, cf.UpVector, cf.LookVector
		local d: Block = { x = p.X, y = p.Y, z = p.Z, r = r, u = u, l = l, a = g.X, b = g.Y, c = g.Z, nr = 0, ball = t:IsA("Part") and t.Shape == Enum.PartType.Ball }
		local ex = abs(r.X) * g.X + abs(u.X) * g.Y + abs(l.X) * g.Z
		local ez = abs(r.Z) * g.X + abs(u.Z) * g.Y + abs(l.Z) * g.Z
		if ex > 400 or ez > 400 then continue end
		for a = floor((p.X - ex) / ZELLE), floor((p.X + ex) / ZELLE) do
			for c = floor((p.Z - ez) / ZELLE), floor((p.Z + ez) / ZELLE) do
				local k = a * 10000 + c
				local liste = raster[k]
				if liste then table.insert(liste, d) else raster[k] = { d } end
			end
		end
		-- Taugt es als Wand? Gerade, eckig, dicht, sichtbar
		if not t:IsA("Part") or t.Shape ~= Enum.PartType.Block or u.Y < 0.999 or g.Y < 1 or max(g.X, g.Z) < 1.6 or t.Transparency > 0.05 or t.Material == Enum.Material.Neon
			or t.Material == Enum.Material.Glass or t:FindFirstChildWhichIsA("DataModelMesh") then continue end
		if not t.CanCollide and max(g.X, g.Z) < 2.5 then continue end
		for _, q in { { l, g.Z, g.X }, { -l, g.Z, g.X }, { r, g.X, g.Z }, { -r, g.X, g.Z } } :: { { any } } do
			local v, tief, halb = q[1] :: Vector3, q[2] :: number, q[3] :: number
			if halb < 1.6 then continue end
			local m = p + v * tief
			local vor = m + v * 1.5 - o.mitte
			if abs(vor.X) > o.w / 2 or abs(vor.Z) > o.h / 2 then continue end
			local aussen = abs(vor.X) > o.w / 2 - 3 or abs(vor.Z) > o.h / 2 - 3
			table.insert(seiten, { b = CFrame.lookAt(m, m - v), lang = halb * 2, unten = p.Y - g.Y, oben = p.Y + g.Y, aussen = aussen, d = d })
		end
	end
	SP.stand.flaechen = #seiten

	-- Alle Stellen, an denen ein Ding hängen könnte (alle 1,5 Studs eine), bunt gemischt
	local auswahl: { { any } } = {}
	for _, s in seiten do
		local platz = s.lang / 2 - SP.KANTE - 1.3
		if platz < 0 then continue end
		local n = floor(platz * 2 / 1.5)
		for i = 0, n do table.insert(auswahl, { s, if n == 0 then 0 else -platz + i * (platz * 2 / n) }) end
	end
	mischen(auswahl, z)
	if not weiter() then return nil end

	local raeume = Raum.stellen()
	local function imRaum(p: Vector3): boolean
		for _, s in raeume do
			local q = s.b:PointToObjectSpace(p)
			if abs(q.X) < s.breit / 2 + 0.4 and q.Z < -0.05 and q.Z > -s.tief - 0.5 and q.Y < s.decke + 0.6 then return true end
		end
		return false
	end
	local marke = 0
	-- Was hängt oder steht vor dieser Stelle? Einmal gesammelt: links, rechts, unten, oben (als Kugel: Mitte und Quadrat des Halbmessers)
	local function davor(s: Seite, wo: CFrame, boden: number): { { number } }
		local p, u, v = wo.Position, wo.RightVector, -wo.LookVector
		local bh, vorn = 3.1, SP.VORN
		local l: { { number } } = {}
		marke += 1
		local x0, x1 = p.X - abs(u.X) * bh + min(0, v.X * vorn), p.X + abs(u.X) * bh + max(0, v.X * vorn)
		local z0, z1 = p.Z - abs(u.Z) * bh + min(0, v.Z * vorn), p.Z + abs(u.Z) * bh + max(0, v.Z * vorn)
		for a = floor(x0 / ZELLE), floor(x1 / ZELLE) do
			for e = floor(z0 / ZELLE), floor(z1 / ZELLE) do
				for _, q in raster[a * 10000 + e] or {} do
					if q.nr == marke or q == s.d then continue end
					q.nr = marke
					local dx, dz = q.x - p.X, q.z - p.Z
					local tief = dx * v.X + dz * v.Z
					local quer = dx * u.X + dz * u.Z
					if q.ball then -- Kugel (auch die riesigen Dünen hinter der Mauer): nur, was von ihr wirklich vor der Wand steht
						local fern = max(0, -tief, tief - vorn)
						local rund = q.a * q.a - fern * fern
						if rund > 0 and tief + q.a > 0.015 then table.insert(l, { quer, q.y, rund }) end
						continue
					end
					local et = q.a * abs(q.r.X * v.X + q.r.Z * v.Z) + q.b * abs(q.u.X * v.X + q.u.Z * v.Z) + q.c * abs(q.l.X * v.X + q.l.Z * v.Z)
					if tief + et < 0.015 or tief - et > vorn then continue end
					local eq = q.a * abs(q.r.X * u.X + q.r.Z * u.Z) + q.b * abs(q.u.X * u.X + q.u.Z * u.Z) + q.c * abs(q.l.X * u.X + q.l.Z * u.Z)
					if abs(quer) - eq >= bh then continue end
					local eh = q.a * abs(q.r.Y) + q.b * abs(q.u.Y) + q.c * abs(q.l.Y)
					if q.y + eh > boden + 0.12 and q.y - eh < boden + 12 then table.insert(l, { quer - eq, quer + eq, q.y - eh, q.y + eh }) end -- (Linien auf dem Boden stören nicht)
				end
			end
		end
		for _, r in raeume do -- Fenster bleiben frei
			local q = wo:ToObjectSpace(r.b)
			if abs(q.Position.Z) < 0.8 and q.LookVector.Z < -0.9 then
				for _, f in r.fenster do
					local x, y = q.Position.X + f.x, r.b.Position.Y
					table.insert(l, { x - f.b / 2 - 0.4, x + f.b / 2 + 0.4, y + Raum.BRUESTUNG - 0.5, y + Raum.OBEN + 0.5 })
				end
			end
		end
		return l
	end
	local function leer(l: { { number } }, y: number, bh: number, hh: number): boolean
		for _, q in l do
			if #q == 3 then
				local hx, hy = max(0, abs(q[1]) - bh), max(0, abs(q[2] - y) - hh)
				if hx * hx + hy * hy < q[3] then return false end
			elseif q[1] < bh and q[2] > -bh and q[3] < y + hh and q[4] > y - hh then
				return false
			end
		end
		return true
	end

	local ergebnis: { Stelle } = {}
	-- Passt dieses Ding an diese Stelle? Dann die Mitte des Bretts auf der Wand
	local function passt(e: { any }, art: string, fern: number, boden: number): CFrame?
		local s, x = e[1] :: Seite, e[2] :: number
		local A = S.ARTEN[art]
		if abs(x) + A.b / 2 + SP.KANTE > s.lang / 2 then return nil end
		local hh = A.h / 2
		local tiefste = max(boden + hh + 0.15, s.unten + hh + 0.1)
		local hoechste = s.oben - hh - 0.4
		local hub = if A.y - hh < 0.6 then SP.HUB_BODEN else SP.HUB -- was am Boden steht, darf höchstens über den Sockel rücken
		if hoechste < tiefste or tiefste - boden > A.y + hub then return nil end
		local y = math.clamp(boden + A.y, tiefste, hoechste)
		local wo = s.b * CFrame.new(x, 0, 0)
		local p = Vector3.new(wo.Position.X, y, wo.Position.Z)
		for _, n in ergebnis do
			local d = n.b.Position - p
			if Vector3.new(d.X, d.Y * 1.5, d.Z).Magnitude < fern then return nil end
			if n.art == art and d.Magnitude < 45 then return nil end
		end
		for _, q in o.meiden do
			local d = (q[1] :: Vector3) - p
			if abs(d.Y) < 9 and Vector3.new(d.X, 0, d.Z).Magnitude < q[2] + A.b / 2 then return nil end
		end
		-- Hängt dort schon ein Rohr oder eine Leiste, rückt es ein Stück hinauf oder hinunter
		local vorher = nil
		for _, plus in SP.STUFEN do
			local yn = math.clamp(boden + A.y + plus, tiefste, hoechste)
			if yn == vorher or yn > boden + A.y + hub then continue end
			vorher = yn
			if leer(e[4], yn, A.b / 2 + SP.LUFT, hh + SP.LUFT) then return wo.Rotation + Vector3.new(p.X, yn, p.Z) end
		end
		return nil
	end
	-- Kann man bequem davor stehen und kommt dort zu Fuß hin? Das fragt am meisten Rechenzeit, darum erst, wenn sonst alles passt (gemerkt je Stelle)
	local function stehen(e: { any }): boolean
		if e[5] == nil then
			local wo = (e[1] :: Seite).b * CFrame.new(e[2], 0, 0)
			local fuss = Vector3.new(wo.Position.X, e[3], wo.Position.Z)
			e[5] = true
			for _, q in STAND do
				if not o.frei(fuss - wo.LookVector * q[1] + wo.RightVector * q[2]) then
					e[5] = false
					e[3] = false -- hier wird es nie etwas
					break
				end
			end
		end
		return e[5]
	end
	-- Boden vor der Wand (gemerkt je Stelle)
	local function begehbar(e: { any }): number?
		if e[3] ~= nil then return if e[3] == false then nil else e[3] end
		e[3] = false
		SP.stand.geprueft += 1
		local s = e[1] :: Seite
		local wo = s.b * CFrame.new(e[2], 0, 0)
		local p, v = wo.Position, -wo.LookVector
		local boden = o.boden(Vector3.new(p.X, s.unten, p.Z) + v * 2)
		if not boden or s.unten > boden + 4 or s.oben < boden + 2.6 then return nil end
		if imRaum(Vector3.new(p.X, boden + 2, p.Z) + v * 0.6) then return nil end
		e[4] = davor(s, wo, boden)
		e[3] = boden
		return boden
	end

	local arten = table.clone(S.WELTEN[o.welt] or S.WELTEN.hall)
	mischen(arten, z)
	local oft: { [string]: number } = {}
	local draussen = 0
	local function nehmen(c: CFrame, art: string, s: Seite)
		table.insert(ergebnis, { b = c, art = art, farbe = floor(z() * 12) })
		oft[art] = (oft[art] or 0) + 1
		if s.aussen then draussen += 1 end
	end
	-- Erst jedes Ding höchstens einmal, mit viel Abstand und höchstens knapp der Hälfte an der Außenmauer; dann immer großzügiger. (Abstand, Anteil außen, wie oft je Art, so viele sollen es werden)
	for _, r in { { SP.ABSTAND, 0.45, 1, o.zahl }, { SP.ABSTAND, 1, 1, o.zahl }, { SP.ENG, 1, 1, SP.WENIG }, { SP.ABSTAND, 1, 2, o.zahl }, { SP.ENG, 1, 3, SP.WENIG } } :: { { number } } do
		for i, e in auswahl do
			if #ergebnis >= r[4] then break end
			if i % 6 == 0 and not weiter() then return nil end
			local s = e[1] :: Seite
			if s.aussen and draussen >= o.zahl * r[2] then continue end
			local boden = begehbar(e)
			if not boden then continue end
			for k, art in arten do
				if (oft[art] or 0) >= r[3] then continue end
				local c = passt(e, art, r[1], boden)
				if c then
					if not stehen(e) then break end
					nehmen(c, art, s)
					table.remove(arten, k) -- dieses Ding nach hinten: Was am längsten nicht dran war, kommt zuerst
					table.insert(arten, art)
					break
				end
			end
		end
	end

	-- Das eine seltene Ding: Es hängt dort, wo man am wenigsten hinsieht (wenig freie Sicht davor, weit weg von der Mitte)
	local selten = table.clone(S.SELTEN)
	mischen(selten, z)
	for _, art in selten do
		local best: CFrame?, wert, seite = nil, math.huge, nil :: Seite?
		local gesehen = 0
		for i, e in auswahl do
			if gesehen >= 24 then break end
			if i % 6 == 0 and not weiter() then return nil end
			local boden = begehbar(e)
			local c = if boden then passt(e, art, SP.ENG, boden :: number) else nil
			if not c or not boden or not stehen(e) then continue end
			gesehen += 1
			local p, u, v = c.Position, c.RightVector, -c.LookVector
			local sicht = 0
			for _, w in { -0.9, 0, 0.9 } do
				local dir = v * math.cos(w) + u * math.sin(w)
				local fuss = Vector3.new(p.X, boden, p.Z)
				for d = 4, 40, 6 do
					local q = fuss + dir * d
					if not o.frei(q) then break end
					sicht += 10
				end
			end
			local ab = (p - o.mitte)
			local w = sicht - 30 * min(1, Vector3.new(ab.X / (o.w / 2), 0, ab.Z / (o.h / 2)).Magnitude)
			if w < wert then best, wert, seite = c, w, e[1] end
		end
		if best and seite then
			nehmen(best, art, seite)
			break
		end
	end
	SP.stand.zahl, SP.stand.sek, SP.stand.laengste = #ergebnis, os.clock() - beginn, laengste
	return ergebnis
end

-- Bretter hinhängen und aufschreiben, was wo ist
local function haengen(ord: Instance, o: Ort, l: { Stelle })
	local f = Instance.new("Folder")
	f.Name = "Spielereien"
	for i, e in l do
		local A = S.ARTEN[e.art]
		f:SetAttribute("Art" .. i, e.art)
		f:SetAttribute("Ort" .. i, e.b)
		f:SetAttribute("Farbe" .. i, e.farbe)
		if o.ab == SP.LOBBY then continue end -- in der Halle baut jeder Rechner auch das Brett selbst (dort zählt jedes Teil, auf „Niedrig“ gibt es weniger Dinge)
		local p = Instance.new("Part")
		p.Name = "Spielbrett"
		p:SetAttribute("Basis", "brett") -- bleibt auch auf „Niedrig“ stehen (Leistung.luau räumt dort sonst kleine Zierteile weg)
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size = Vector3.new(A.b, A.h, S.BRETT)
		p.CFrame = e.b * CFrame.new(0, 0, S.BRETT / 2)
		p.Color, p.Material = S.brett(e.art, e.farbe)
		p.Parent = f -- (steht sofort da: So hängen die Rechner nichts anderes an diese Stelle)
	end
	f:SetAttribute("Ab", o.ab)
	f:SetAttribute("Zahl", #l)
	f.Parent = ord
end

local function los(ord: Instance, o: Ort, alle: { Instance }, sanft: boolean)
	plaetze[if o.ab == 0 then "karte" else "lobby"] = {}
	local function tun()
		-- Solange noch gesucht wird, fehlt der Karte „ein Teil“: Die Rechner der Spieler warten darauf (Zierwerk.luau, höchstens 4 s) und hängen dann keine Rohre und Fugen dorthin
		local zier = if sanft then ord:FindFirstChild("Zierde") else nil
		local zahl = if zier then zier:GetAttribute("Zahl") else nil
		if zier and type(zahl) == "number" then zier:SetAttribute("Zahl", zahl + 1) end
		local l = suchen(o, alle, sanft)
		if not l or not o.da() then return end
		plaetze[if o.ab == 0 then "karte" else "lobby"] = l
		haengen(ord, o, l)
		if zier and zahl then zier:SetAttribute("Zahl", zahl) end
	end
	if sanft then task.spawn(tun) else tun() end
end

-- K: das Kartenmodul (als Wert übergeben, damit sich die beiden nicht gegenseitig laden)
function SP.karte(K: any, ord: Instance, m: any, alle: { Instance }, sanft: boolean?)
	local meiden: { { any } } = {}
	local boden: (p: Vector3) -> number? = function() return 0 end
	local frei: (p: Vector3) -> boolean = function(p) return K.frei(p.X, p.Z, 1.1) end
	if m.zm then
		for _, p in ZK.PLAETZE do table.insert(meiden, { p.pos, 6.5 }) end
		for _, t in ZK.TUEREN do table.insert(meiden, { t.pos, 6 }) end
		boden = function(p: Vector3): number?
			-- Welcher Raum liegt vor dieser Wand? Von ihrer Unterkante aus und ein Stück darüber
			for _, h in { 0.5, 3 } do
				local q = p + Vector3.new(0, h, 0)
				if ZmWege.raumVon(q) and not ZmWege.istTreppe(q) then return ZmWege.bodenBei(q) end
			end
			return nil
		end
		frei = function(p: Vector3): boolean -- auch in Räumen, deren Tür noch zu ist
			local q = ZmWege.freierPlatz(p + Vector3.new(0, 0.5, 0), nil, 2)
			return q ~= nil and Vector3.new(q.X - p.X, 0, q.Z - p.Z).Magnitude < 1.5
		end
	elseif m.rk then
		local E = 1 / D.MASS
		if m.feld then
			-- nur auf ebenem Feld (nicht im Graben), nicht in Türen und nicht auf den Plätzen für spätere Bauten (RkFeld.PLAETZE)
			boden = function(p: Vector3): number? return if p.Y > -2 and RkWege.obenBei(p.X, p.Z) == 0 then 0 else nil end
			for _, h in RF.HAEUSER do
				for _, o in h.oeff do
					if o.tuer then table.insert(meiden, { if o.seite == "n" then Vector3.new(o.m, 3, h.z0) elseif o.seite == "s" then Vector3.new(o.m, 3, h.z1) elseif o.seite == "w" then Vector3.new(h.x0, 3, o.m) else Vector3.new(h.x1, 3, o.m), 6.5 }) end
				end
			end
			for _, q in RF.PLAETZE do table.insert(meiden, { Vector3.new(q.x, 3, q.z), 6 }) end
		end
		local function dazu(x: number, y: number, weit: number) table.insert(meiden, { Vector3.new(x * E - m.w / 2, 3, y * E - m.h / 2), weit }) end
		for _, q in RD.STAENDER do dazu(q.x, q.y, 10) end
		for i, B in RD.BASEN do
			dazu(B.x, B.y, if i <= 2 then 34 else 14)
			for _, q in B.slots or {} do dazu(q[1], q[2], 14) end
			for _, q in B.sp or {} do dazu(q[1], q[2], 10) end
			if B.silo then dazu(B.silo[1], B.silo[2], 20) end
		end
		if Regelwerk.wert("rkArt") == "alle" then -- acht kleine Stellungen
			for _, o in RkAlle.ORTE do table.insert(meiden, { o.pos + Vector3.new(0, 3, 0), 30 }) end
		end
	end
	los(ord, {
		name = "karte" .. tostring(m.n), welt = if m.zm then "zmb" else m.th, mitte = Vector3.zero, w = m.w, h = m.h, ab = 0,
		zahl = if m.zm then SP.ZAHL.zm elseif m.rk then SP.ZAHL.rk elseif m.big then SP.ZAHL.gross else SP.ZAHL.klein,
		boden = boden, frei = frei, meiden = meiden, da = function() return K.ordner == ord end,
	}, alle, sanft == true)
end

-- Die Halle hat kein Wegenetz: Frei ist, wo in Körperhöhe nichts Festes steht
function SP.halle(ord: Instance, mitte: Vector3, sofort: boolean?)
	local alle = ord:GetDescendants()
	local fest: { BasePart } = {}
	for _, t in alle do
		if t:IsA("BasePart") and t.CanCollide and t.Position.Y - t.Size.Magnitude / 2 < 5 and t.Position.Y + t.Size.Y / 2 > 0.6 then table.insert(fest, t) end
	end
	local meiden: { { any } } = {}
	for _, g in HM.PORTALE do table.insert(meiden, { mitte + Vector3.new(g.x, 3, g.z), 16 }) end
	for _, w in HM.KOJEN do table.insert(meiden, { mitte + HM.ort(w, HM.GERAET_R), 9 }) end
	los(ord, {
		name = "lobby", welt = "lobby", mitte = mitte, w = HM.RADIUS * 2, h = HM.RADIUS * 2, ab = SP.LOBBY, zahl = SP.ZAHL.lobby,
		boden = function(p: Vector3): number? return if p.Y < 3 then 0 else nil end,
		frei = function(p: Vector3): boolean
			for _, t in fest do
				local q, g = t.CFrame:PointToObjectSpace(p + Vector3.new(0, 2.5, 0)), t.Size / 2
				if abs(q.X) < g.X + 1.1 and abs(q.Z) < g.Z + 1.1 and abs(q.Y) < g.Y + 2 then return false end
			end
			return true
		end,
		meiden = meiden, da = function() return ord.Parent ~= nil end,
	}, alle, not sofort)
end

function SP.liste(wo: string?): { Stelle } return plaetze[wo or "karte"] or {} end

-- ---------- Benutzen ----------
local spielerAb: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
local dingAb: { [number]: number } = {}
-- Der Spieler will Ding nr benutzen. Geprüft wird hier: gibt es das, lebt er, steht er davor, nicht zu oft. Es passiert nichts weiter, als dass es alle sehen
function SP.benutzen(sp: Player, nr: any): boolean
	if type(nr) ~= "number" or nr ~= nr or nr % 1 ~= 0 or nr < 1 or nr > 2 * SP.LOBBY then return false end
	local lobby = nr > SP.LOBBY
	local e = SP.liste(if lobby then "lobby" else "karte")[if lobby then nr - SP.LOBBY else nr]
	if not e then return false end
	local f = sp.Character
	local hum = f and f:FindFirstChildOfClass("Humanoid")
	local w = f and f.PrimaryPart
	if not hum or hum.Health <= 0 or not w then return false end
	local q = e.b:PointToObjectSpace(w.Position)
	if q.Z < -0.5 or abs(q.Y) > 7 or Vector3.new(q.X, 0, q.Z).Magnitude > S.NAH_SERVER then return false end
	local jetzt = os.clock()
	if jetzt < (spielerAb[sp] or 0) or jetzt < (dingAb[nr] or 0) then return false end
	spielerAb[sp], dingAb[nr] = jetzt + S.TAKT_SPIELER, jetzt + S.TAKT_DING
	Netz.holen("Effekt"):FireAllClients("spielerei", { nr = nr, u = sp.UserId })
	return true
end

return SP
