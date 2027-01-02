--!strict
-- Raketenkrieg: wie die Waren aus shared/RkWaren.luau aussehen, jede in drei Stufen. Wie bei Turm und Schildgenerator stellt der Server einfache Klötze
-- hin (Attribute „Basis“, „Stufe“, „Leben“, „Neu“, „Still“, „Feuer“), Basenbild.luau ruft die Baupläne hier auf. Dieselben Modelle zeigt das Menü.
-- Maße: vorn ist −Z, unten ist y = 0, alles bleibt im Klotz des Servers (nur Rohre über Kopfhöhe ragen heraus).
-- Bewegung, Teilchen und Töne je Ware stehen gleich beim Bauplan (takt, mehr, beiSchuss) und unten bei den Ereignissen; Risse, Aufbau und Hülsen: Rkregung.luau.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local TweenService = game:GetService("TweenService")
local RS = game:GetService("ReplicatedStorage")
local W = require(RS.Shared.RkWaren)
local Bau = require(RS.Shared.Bau)
local D: any = require(RS.Shared.Daten)
local Effekte = require(script.Parent.Effekte)
local Basenbild = require(script.Parent.Basenbild)
local Raketenbild = require(script.Parent.Raketenbild)
local Rkknall = require(script.Parent.Rkknall)
local Ton = require(script.Parent.Ton)
local K = require(script.Parent.Effektkasten)
local WZ = Basenbild.werkzeug
local FX = Effekte.bausteine

local KB = {}
KB.beiWare = {} :: { [string]: { (any) -> () } } -- Wer auf ein Ereignis zu Waren („rkware“) hören will, trägt sich hier ein: Name des Ereignisses → Funktionen

local rgb, PI = Color3.fromRGB, math.pi
local NEON, METALL, RIFFEL, STOFF, HOLZ, STEIN = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.DiamondPlate, Enum.Material.Leather, Enum.Material.Wood, Enum.Material.Concrete
local STAHL, HELL, DUNKEL, SCHWARZ = rgb(146, 154, 168), rgb(200, 207, 218), rgb(78, 84, 98), rgb(36, 39, 48)
local GELB, KUPFER, ROT, GRUEN, BLAU, GLUT = rgb(246, 188, 38), rgb(198, 120, 64), rgb(255, 58, 44), rgb(120, 236, 130), rgb(110, 200, 255), rgb(255, 126, 40)
local SAND, SAND2, OLIV, BRAUN, WEISS, BETON = rgb(158, 136, 98), rgb(126, 110, 80), rgb(96, 108, 72), rgb(126, 92, 58), rgb(238, 240, 244), rgb(140, 138, 132)
local BEIDE = { -1, 1 }
local NULL = CFrame.new()
local function dreh(x: number, y: number, z: number): CFrame return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z)) end
local function stange(z: any, dick: number, a: Vector3, e: Vector3, farbe: Color3, mat: Enum.Material?, o: any?): any
	local m, v = (a + e) / 2, e - a
	local x: any = o or {}
	x.r = CFrame.lookAt(Vector3.zero, v, if math.abs(v.Unit.Y) > 0.98 then Vector3.xAxis else Vector3.yAxis)
	return z.k(dick, dick, v.Magnitude, m.X, m.Y, m.Z, farbe, mat, x)
end
-- Betonfuß mit Kante in der Farbe des Teams und Stufenstrichen vorn: So viele leuchten, wie der Bau Stufen hat
local function fuss(b: any, x: number, t: number, hoch: number)
	local z = b.z
	z.k(x, hoch, t, 0, hoch / 2, 0, BETON, STEIN)
	z.k(x - 0.3, 0.16, t - 0.3, 0, hoch + 0.08, 0, b.team, METALL)
	for i = 1, 3 do z.k(0.42, 0.2, 0.08, (i - 2) * 0.56, hoch * 0.55, -t / 2 - 0.03, if i <= b.stufe then GELB else SCHWARZ, if i <= b.stufe then NEON else METALL, { ab = 2 }) end
end
local function nieten(z: any, n: number, r: number, y: number, farbe: Color3?)
	for i = 1, n do
		local w = i / n * 2 * PI
		z.k(0.2, 0.2, 0.2, math.cos(w) * r, y, math.sin(w) * r, farbe or HELL, METALL, { ab = 3 })
	end
end
-- Drehkopf, der einem Ziel folgt. kopf = Drehachse, rohr = Achse der Rohre darüber; muendungen = Enden der Rohre
local function kopf(b: any, achse: Vector3, rohr: Vector3, tempo: number, ruhe: number): (any, any)
	local g, r = WZ.gruppe(b, CFrame.new(achse)), WZ.gruppe(b, CFrame.new(achse + rohr))
	b.gier, b.nick, b.stoss, b.lauf = 0, ruhe, 0, 1
	b.enden = {} :: { Vector3 }
	b.muendung = function(ziel: Vector3): (Vector3, CFrame)
		local v = b.ort:PointToObjectSpace(ziel) - achse - rohr
		local gier, nick = math.atan2(-v.X, -v.Z), math.atan2(v.Y, math.max(0.1, math.sqrt(v.X * v.X + v.Z * v.Z)))
		b.lauf = b.lauf % #b.enden + 1
		local cf = b.ort * CFrame.new(achse) * CFrame.Angles(0, gier, 0) * CFrame.new(rohr) * CFrame.Angles(nick, 0, 0) * CFrame.new(b.enden[b.lauf])
		return cf.Position, cf
	end
	b.takt = function(dt: number, jetzt: number)
		-- Schwenkt er nur vor sich hin, reicht in der Ferne jedes vierte Bild
		if (b.weit or 0) > 60 and b.stoss <= 0 and not b.mehr and not (b.ziel and jetzt < b.zielBis) then
			b.rest = (b.rest or 0) + dt
			if b.rest < 0.06 then return end
			dt = b.rest
		end
		b.rest = 0
		local gier, nick, s = math.sin(jetzt * 0.4 + b.saat * 6.28) * 0.9, ruhe, 0.7 * dt
		if b.ziel and jetzt < b.zielBis then
			local v = b.ort:PointToObjectSpace(b.ziel) - achse - rohr
			gier, nick, s = math.atan2(-v.X, -v.Z), math.atan2(v.Y, math.max(0.1, math.sqrt(v.X * v.X + v.Z * v.Z))), tempo * dt
		elseif not b.strom then
			s = 0
		end
		local weich = math.min(1, dt * Basenbild.WEICH) -- bremst kurz vor dem Ziel ab
		b.gier += math.clamp(((gier - b.gier + PI) % (2 * PI) - PI) * weich, -s, s)
		b.nick += math.clamp((nick - b.nick) * weich, -s, s)
		b.stoss = math.max(0, b.stoss - dt * 8)
		local c = CFrame.new(achse) * CFrame.Angles(0, b.gier, 0)
		g.setzen(c)
		r.setzen(c * CFrame.new(rohr) * CFrame.Angles(b.nick, 0, 0) * CFrame.new(0, 0, b.stoss * 0.35))
		local mehr: any = b.mehr
		if mehr ~= nil then (mehr :: (number, number) -> ())(dt, jetzt) end
	end
	return g, r
end

local BAU: { [string]: (any) -> () } = {}

-- Teile, die nach dem Schuss fehlen und langsam wieder nachgeschoben werden (Abfangrakete). l = { { teil, halt, c0 } }, auf = so weit hinten fangen sie an
local function nachschieben(l: { any }, x: number, auf: number)
	local da = math.clamp((x - 0.35) / 0.6, 0, 1)
	local e = 1 - (1 - da) ^ 2
	for _, q in l do
		q.teil.LocalTransparencyModifier = if x < 0.35 then 1 else 0
		q.halt.C0 = CFrame.new(0, 0, auf * (1 - e)) * q.c0
	end
end

-- ---------- Luftabwehr ----------
-- Eine, zwei, drei schlanke Abfangraketen schräg im Starttisch
BAU.abfang = function(b: any)
	local z = b.z
	fuss(b, 5.4, 5.4, 0.8)
	z.w(4, 0.7, 0, 1.2, 0, DUNKEL, METALL)
	z.k(2.6, 1.6, 2.4, 0, 2.1, 0.8, b.teamDunkel, METALL)
	nieten(z, 8, 1.85, 1.6)
	local g, r = kopf(b, Vector3.new(0, 1.6, 0), Vector3.new(0, 1.7, 0.6), 4, 0.95)
	for _, s in BEIDE do g.k(0.4, 2, 1.6, s * 1.9, 0.9, 0.5, STAHL, METALL) end
	r.k(3.4, 0.4, 3.4, 0, -0.45, 0, SCHWARZ, RIFFEL)
	local plaetze = if b.stufe == 1 then { 0 } elseif b.stufe == 2 then { -0.8, 0.8 } else { -1.15, 0, 1.15 }
	b.ladung = {}
	for _, x in plaetze do
		local l = {}
		local function merken(t: any)
			local halt = t and t:FindFirstChild("Halt")
			if halt then table.insert(l, { teil = t, halt = halt, c0 = halt.C0 }) end
		end
		table.insert(b.ladung, { teile = l, ab = nil :: number? })
		r.k(0.3, 0.3, 4.4, x, -0.12, -0.2, HELL, METALL, { ab = 2 })
		merken(r.l(0.72, 3.4, x, 0.36, -0.1, WEISS, METALL))
		merken(r.l(0.76, 0.4, x, 0.36, -1.1, b.team))
		merken(r.kegel(0.72, 1.1, x, 0.36, -2.3, ROT, METALL, { r = dreh(-90, 0, 0) }))
		for i = 0, 3 do
			r.vor = CFrame.new(x, 0.36, 1.2) * CFrame.Angles(0, 0, i * PI / 2 + PI / 4)
			merken(r.k(0.08, 0.5, 0.8, 0, 0.5, 0, b.team, METALL, { ab = 2 }))
		end
		r.vor = NULL
		table.insert(b.enden, Vector3.new(x, 0.36, -2.8))
	end
	-- Abgefeuert: Der Platz ist leer, heißer Rauch schlägt nach hinten hinaus; so lange, wie der Server lädt, fährt eine neue von hinten hinein
	local lade = W.VON.abfang.takt[b.stufe] * 0.9
	b.beiSchuss = function(nr: number)
		local q = b.ladung[nr]
		if q then q.ab = os.clock() end
		K.dampf(r.wurzel.CFrame:PointToWorldSpace(Vector3.new(0, 0, 2.4)), r.wurzel.CFrame.LookVector * -1, 9, rgb(214, 208, 200))
		K.ton("rk_zisch", 0.8, 0.45, r.wurzel.Position, 170)
	end
	b.mehr = function(_dt: number, jetzt: number)
		for _, q in b.ladung do
			if not q.ab then continue end
			local x = (jetzt - q.ab) / lade
			local steht = x < 0.35
			if not steht or not q.leer then nachschieben(q.teile, x, 3.2) end -- solange der Platz leer ist, bewegt sich nichts
			q.leer = steht
			if x >= 1 then
				q.ab = nil
				K.ton("rk_klack", 1.3, 0.3, r.wurzel.Position, 60)
			end
		end
	end
end
-- Schnelle Vierlings-Kanone mit Trommeln; Stufe 2: sechs Rohre, Stufe 3: acht und ein eigener Suchspiegel
BAU.schnellflak = function(b: any)
	local z = b.z
	fuss(b, 4.6, 4.6, 0.7)
	z.w(3.2, 1.1, 0, 1.3, 0, STAHL, METALL)
	z.w(3.3, 0.24, 0, 1.7, 0, b.team, NEON)
	nieten(z, 8, 1.6, 1.15)
	local g, r = kopf(b, Vector3.new(0, 1.9, 0), Vector3.new(0, 1.5, 0), 12, 0.7)
	g.k(2.2, 1.1, 2.2, 0, 0.55, 0.3, b.teamDunkel, METALL)
	for _, s in BEIDE do
		g.k(0.4, 1.9, 1.3, s * 1.25, 1.2, 0, DUNKEL, METALL)
		g.q(1.3, 0.5, s * 1.7, 1.3, 0.3, OLIV, METALL)
		if b.stufe >= 2 then g.q(1.4, 0.16, s * 1.95, 1.3, 0.3, GELB, METALL, { ab = 2 }) end
	end
	r.k(1.9, 1, 1.3, 0, 0, 0, STAHL, METALL)
	local reihen = b.stufe + 1
	b.rohre = {}
	-- Die Trommeln rücken bei jedem Schuss ein Stück weiter
	local trommel: { any } = {}
	b.beiSchuss = function() b.rueckt = 1 end
	b.mehr = function(dt: number)
		if (b.rueckt or 0) <= 0 then return end
		b.rueckt = math.max(0, b.rueckt - dt * 6)
		b.trommelW = (b.trommelW or 0) + dt * 5
		for _, q in trommel do q.halt.C0 = q.achse * CFrame.Angles(q.w + b.trommelW, 0, 0) * CFrame.new(0, 0.66, 0) end
	end
	for _, s in BEIDE do
		for i = 0, 4 do
			local achse = CFrame.new(s * 1.7, 1.3, 0.3)
			g.vor = achse * CFrame.Angles(i * 2 * PI / 5, 0, 0)
			local t = g.k(0.5, 0.2, 0.2, 0, 0.66, 0, KUPFER, METALL, { ab = 2 })
			local halt = t and t:FindFirstChild("Halt")
			if halt then table.insert(trommel, { halt = halt, achse = achse, w = i * 2 * PI / 5 }) end
		end
	end
	g.vor = NULL
	for i = 1, reihen do
		for _, s in BEIDE do
			local y = (i - (reihen + 1) / 2) * 0.42
			table.insert(b.rohre, { teil = r.l(0.26, 2.8, s * 0.5, y, -1.9, SCHWARZ, METALL), farbe = SCHWARZ })
			r.l(0.38, 0.3, s * 0.5, y, -3.2, KUPFER, METALL, { ab = 2 })
			table.insert(b.enden, Vector3.new(s * 0.5, y, -3.4))
		end
	end
	if b.stufe >= 3 then
		g.w(0.2, 1.2, 0, 2.3, 1.2, HELL, METALL)
		g.schale(1.8, 1.3, 0.4, 0, 3, 1.05, WEISS, METALL)
		g.ball(0.3, 0, 3, 0.7, ROT, NEON, { ab = 2 })
	end
end
-- Kugel aus Licht zwischen gebogenen Rippen: drei, fünf, sieben Rippen
BAU.kuppel = function(b: any)
	local z = b.z
	fuss(b, 4.6, 4.6, 0.7)
	z.w(3.4, 0.9, 0, 1.2, 0, DUNKEL, METALL)
	z.w(1.4, 1.2, 0, 2.2, 0, STAHL, METALL)
	WZ.ring(z, 10, 1.9, 0.3, 0.3, 1.75, b.team, NEON)
	local n = 1 + b.stufe * 2
	for i = 0, n - 1 do
		z.vor = CFrame.Angles(0, i / n * 2 * PI, 0)
		stange(z, 0.34, Vector3.new(0, 1.2, -2), Vector3.new(0, 3.1, -2.1), STAHL, METALL)
		stange(z, 0.3, Vector3.new(0, 3.1, -2.1), Vector3.new(0, 4.6, -1.35), HELL, METALL)
		z.ball(0.42, 0, 4.7, -1.25, BLAU, NEON, { ab = 2 })
	end
	z.vor = NULL
	local k = WZ.gruppe(b, CFrame.new(0, 3.5, 0))
	k.ball(1.5 + b.stufe * 0.2, 0, 0, 0, rgb(190, 232, 255), NEON)
	for i = 1, b.stufe do
		k.vor = CFrame.Angles(i * 1.1, i * 0.7, 0)
		WZ.ring(k, 10, 1.15 + i * 0.14, 0.12, 0.12, 0, BLAU, NEON, { ab = 2 })
	end
	k.vor = NULL
	b.schubs = 0 -- nach einem Treffer wirbelt die Kugel kurz schneller
	b.winkel = 0
	b.takt = function(dt: number, jetzt: number)
		if not b.strom then return end
		b.schubs = math.max(0, b.schubs - dt * 0.8)
		local haelt = b.klotz == nil or b.klotz:GetAttribute("Schirm") ~= false
		b.winkel += dt * ((if haelt then 0.9 else 0.15) + b.schubs * 7)
		k.setzen(CFrame.new(0, (if haelt then 3.5 else 2.9) + math.sin(jetzt * 1.4) * 0.12, 0) * CFrame.Angles(0, b.winkel, 0))
	end
end
-- Mast mit drehender Schüssel; je Stufe größer, Stufe 3 mit zweiter Antenne
BAU.radar = function(b: any)
	local z, n = b.z, b.stufe
	fuss(b, 5.4, 5.4, 0.7)
	z.k(3, 2.3, 2.4, 0, 1.9, 0.9, b.teamDunkel, METALL)
	z.k(1.9, 1, 0.12, 0, 2.2, -0.34, SCHWARZ, METALL, { ab = 2 })
	for i = 0, n do z.k(0.3, 0.5, 0.08, -0.6 + i * 0.42, 2.1, -0.42, GRUEN, NEON, { ab = 2 }) end
	for i = 0, 3 do
		local w = i * PI / 2 + PI / 4
		stange(z, 0.3, Vector3.new(math.cos(w) * 2.5, 0.8, math.sin(w) * 2.5), Vector3.new(math.cos(w) * 0.6, 5.2, math.sin(w) * 0.6), STAHL, METALL)
	end
	z.w(1.5, 0.4, 0, 5.3, 0, SCHWARZ, METALL)
	local k = WZ.gruppe(b, CFrame.new(0, 5.5, 0))
	k.w(0.6, 0.9, 0, 0.4, 0, HELL, METALL)
	local g = 2.4 + n * 0.95
	k.vor = CFrame.new(0, 1.35, 0) * CFrame.Angles(0.22, 0, 0)
	k.schale(g, g * 0.56, 0.7, 0, 0, 0.1, WEISS, METALL)
	k.schale(g * 0.8, g * 0.42, 0.5, 0, 0, -0.12, b.team, METALL)
	k.k(0.16, 0.16, 1.2, 0, 0, -0.8, STAHL, METALL)
	k.ball(0.44, 0, 0, -1.4, ROT, NEON)
	k.vor = NULL
	if n >= 2 then for _, s in BEIDE do k.k(0.5, 0.3, 1.1, s * 0.8, 0.5, 0.8, DUNKEL, METALL) end end
	if n >= 3 then
		k.k(3.4, 0.7, 0.24, 0, 0.5, 1.5, DUNKEL, METALL)
		for i = -2, 2 do k.k(0.4, 0.5, 0.1, i * 0.62, 0.5, 1.66, GELB, NEON, { ab = 2 }) end
	end
	b.takt = function(dt: number) if b.strom then
		b.gier += dt * (0.8 + n * 0.25)
		k.setzen(CFrame.new(0, 5.5, 0) * CFrame.Angles(0, b.gier, 0))
	end end
end
-- Ein Kern aus bemaltem Blech: vorn täuschend echt, hinten Stützen. Stufe 2 mit Lichterkranz, Stufe 3 mit zwei falschen Rohren
BAU.taeusch = function(b: any)
	local z, n = b.z, b.stufe
	z.k(7.6, 0.3, 7.6, 0, 0.15, 0, BRAUN, HOLZ)
	z.k(6.6, 4, 6.6, 0, 2.3, 0, HELL:Lerp(b.team, 0.25), METALL)
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		z.k(5.4, 2.6, 0.16, 0, 2.3, -3.38, if i % 2 == 0 then b.teamDunkel else DUNKEL, METALL)
		z.k(0.5, 4.2, 0.5, 3.3, 2.3, -3.3, BRAUN, HOLZ)
		for _, s in BEIDE do z.k(1.5, 0.7, 0.08, s * 1.4, 2.8, -3.5, if s > 0 then SAND else SAND2, STOFF, { ab = 2, r = dreh(0, 0, s * 9) }) end -- aufgemalte Flicken
	end
	z.vor = NULL
	z.k(7, 0.3, 7, 0, 4.4, 0, DUNKEL, METALL)
	z.k(3.2, 1.2, 3.2, 0, 5.1, 0, b.team, if n >= 2 then NEON else STOFF)
	if n >= 2 then
		for i = 0, 7 do
			local w = i / 8 * 2 * PI
			z.ball(0.42, math.cos(w) * 3, 4.75, math.sin(w) * 3, GELB, NEON)
		end
	end
	if n >= 3 then for _, s in BEIDE do
		z.k(1.1, 0.9, 1.4, s * 2.6, 5, -1.6, OLIV, METALL)
		z.l(0.34, 1.7, s * 2.6, 5.1, -2.9, BRAUN, HOLZ)
	end end
	z.w(0.16, 1.1, 2.9, 5.1, 2.9, BRAUN, HOLZ, { ab = 3 })
end

-- ---------- Verteidigung am Boden ----------
-- Ein, zwei, drei Läufe hinter einem Schutzschild; ab Stufe 2 mit Dach
BAU.mg = function(b: any)
	local z, n = b.z, b.stufe
	fuss(b, 3.8, 3.8, 0.7)
	for i = 0, 3 do
		z.vor = CFrame.Angles(0, i * PI / 2, 0)
		z.k(3.1, 1.4, 0.36, 0, 1.5, -1.5, SAND, STOFF)
		z.k(2.9, 0.1, 0.4, 0, 1.5, -1.53, SAND2, STOFF, { ab = 2 })
	end
	z.vor = NULL
	z.w(1.5, 2.2, 0, 1.9, 0, DUNKEL, METALL)
	local g, r = kopf(b, Vector3.new(0, 3, 0), Vector3.new(0, 0.75, -0.1), 14, 0)
	g.w(1.9, 0.3, 0, 0.1, 0, SCHWARZ, METALL)
	g.k(0.9, 0.8, 1, 0, 0.5, 0.3, STAHL, METALL)
	for _, s in BEIDE do g.k(1, 1.5, 0.18, s * 0.95, 0.85, -0.85, b.team, METALL, { r = dreh(0, -s * 16, 0) }) end
	g.k(0.8, 0.8, 0.9, 1.05, 0.4, 0.5, OLIV, METALL)
	if n >= 2 then
		g.k(2.7, 0.16, 2.4, 0, 1.85, 0.2, b.teamDunkel, METALL)
		for _, s in BEIDE do g.k(0.14, 1.4, 0.14, s * 1.2, 1.1, 1.2, STAHL, METALL) end
	end
	if n >= 3 then g.k(0.8, 0.8, 0.9, -1.05, 0.4, 0.5, OLIV, METALL) end
	r.k(0.5 + n * 0.24, 0.5, 1.5, 0, 0, 0, SCHWARZ, METALL)
	b.rohre = {}
	for i = 1, n do
		local x = (i - (n + 1) / 2) * 0.4
		table.insert(b.rohre, { teil = r.l(0.22, 2.2, x, 0.05, -1.7, DUNKEL, METALL), farbe = DUNKEL })
		r.l(0.32, 0.9, x, 0.05, -1.3, STAHL, METALL, { ab = 2 })
		table.insert(b.enden, Vector3.new(x, 0.05, -2.9))
	end
end
-- Kurzes dickes Rohr in einem Ring aus Säcken; Stufe 2 mit Ladeschale, Stufe 3 zwei Rohre
BAU.moerser = function(b: any)
	local z, n = b.z, b.stufe
	z.w(4, 0.5, 0, 0.25, 0, BETON, STEIN)
	for i = 0, 7 do
		z.vor = CFrame.Angles(0, i * PI / 4, 0)
		z.k(1.35, 0.62, 0.6, 0, 0.8, -1.65, if i % 2 == 0 then SAND else SAND2, STOFF)
		if n >= 2 then z.k(1.25, 0.56, 0.56, 0, 1.36, -1.62, if i % 2 == 0 then SAND2 else SAND, STOFF) end
	end
	z.vor = NULL
	for i = 1, 3 do z.k(0.3, 0.2, 0.08, (i - 2) * 0.42, 0.3, -2.02, if i <= n then GELB else SCHWARZ, if i <= n then NEON else METALL, { ab = 2 }) end
	local l = if n >= 3 then { -0.62, 0.62 } else { 0 }
	local r = WZ.gruppe(b, CFrame.new(0, 1.2, 0.3) * dreh(-28, 0, 0))
	r.k(if n >= 3 then 2.6 else 1.6, 0.4, 1.4, 0, 0, 0, SCHWARZ, METALL)
	for _, x in l do
		r.w(1.05, 2.6, x, 1.4, 0, b.teamDunkel, METALL)
		r.w(1.2, 0.34, x, 2.6, 0, HELL, METALL)
		r.w(0.8, 0.06, x, 2.79, 0, SCHWARZ)
		r.w(1.14, 0.3, x, 1.1, 0, b.team, NEON)
	end
	if n >= 2 then
		z.k(1.4, 0.7, 0.8, 1.1, 0.9, 1, OLIV, METALL)
		for i = -1, 1 do z.ball(0.42, 1.1 + i * 0.42, 1.35, 1, ROT, METALL) end
	end
	-- Granate zum Nachladen: hebt sich über die Mündung und rutscht hinein, kurz bevor er wieder schießen kann
	local gr = WZ.gruppe(b, CFrame.new(0, 1.2, 0.3) * dreh(-28, 0, 0))
	local granate: { any } = {}
	for _, x in l do
		local koerper, spitze = gr.w(0.6, 0.9, x, 0, 0, OLIV, METALL, { t = 1 }), gr.kegel(0.6, 0.6, x, 0.72, 0, ROT, METALL, { t = 1 })
		granate[#granate + 1] = koerper
		granate[#granate + 1] = spitze
	end
	b.stoss = 0
	b.muendungen = l
	b.rohrOrt = r.wurzel
	local lade = W.VON.moerser.takt[n]
	b.takt = function(dt: number, jetzt: number)
		b.stoss = math.max(0, b.stoss - dt * 3)
		local sitzt = CFrame.new(0, 1.2 - b.stoss * 0.5, 0.3) * dreh(-28, 0, 0)
		r.setzen(sitzt)
		if not b.schussAb then return end
		local x = (jetzt - b.schussAb) / lade
		local da = x > 0.45 and x < 0.86
		if da ~= b.granateDa then
			b.granateDa = da
			for _, t in granate do t.Transparency = if da then 0 else 1 end
			if not da and x >= 0.86 then
				b.schussAb = nil
				K.ton("rk_klack", 1.5, 0.35, r.wurzel.Position, 60)
			end
		end
		if da then
			local q = (x - 0.45) / 0.41
			gr.setzen(sitzt * CFrame.new(0, if q < 0.6 then 4.4 - 0.5 * math.cos(q * 5) else 4.6 - 3.1 * ((q - 0.6) / 0.4) ^ 2, 0))
		end
	end
end
-- Tank mit Düse; je Stufe ein Tank mehr und eine breitere Düse
BAU.flammen = function(b: any)
	local z, n = b.z, b.stufe
	fuss(b, 3.4, 3.4, 0.6)
	z.w(1.8, 1.8, 0, 1.5, 0, DUNKEL, METALL)
	for i = 1, n do
		z.vor = CFrame.Angles(0, PI + (i - (n + 1) / 2) * 1.15, 0)
		z.w(0.95, 2.1, 0, 1.75, -1.15, ROT, METALL)
		z.ball(0.95, 0, 2.8, -1.15, ROT, METALL)
		z.w(0.99, 0.24, 0, 1.9, -1.15, GELB, nil, { ab = 2 })
	end
	z.vor = NULL
	local g, r = kopf(b, Vector3.new(0, 2.5, 0), Vector3.new(0, 1, -0.2), 9, -0.08)
	g.w(1.6, 0.4, 0, 0.1, 0, STAHL, METALL)
	g.k(1.3, 1.3, 1.3, 0, 0.9, 0.2, b.teamDunkel, METALL)
	g.k(1.4, 0.2, 1.4, 0, 1.6, 0.2, b.team, METALL)
	r.l(0.4, 1.7, 0, 0, -1, SCHWARZ, METALL)
	r.kegel(0.6 + n * 0.16, 0.8, 0, 0, -1.8, KUPFER, METALL, { r = dreh(90, 0, 0) })
	r.ball(0.26, 0, -0.34, -1.9, GLUT, NEON)
	table.insert(b.enden, Vector3.new(0, 0, -2.2))
	local p = WZ.ort(b, 0, 3.5, 0)
	local f = FX.strahler(p, "Flammenstrahl", FX.FEUER, 0.42, 26, 7, FX.zahl(0.7, 2.2, 3), FX.zahl(0.1, 0.4, 1), rgb(255, 170, 80), 0.9)
	f.EmissionDirection = Enum.NormalId.Front
	f.Rate = 0
	b.haken = { strahl = f, ort = p }
	-- Zündflamme an der Düse (brennt immer), Glutfetzen am Ende des Strahls, Fauchen, solange er sprüht; danach tropft es noch
	local zuend = FX.strahler(p, "Zuendflamme", FX.FEUER, 0.3, 2.5, 6, FX.zahl(0.3, 0.42, 0.1), FX.zahl(0.1, 0.4, 1), rgb(120, 190, 255), 1)
	zuend.EmissionDirection = Enum.NormalId.Front
	local fetzen = FX.strahler(p, "Glutfetzen", FX.SCHEIN, 0.8, 36, 13, FX.zahl(0.3, 0.2, 0.05), FX.zahl(0, 0.2, 1), rgb(255, 170, 70), 1)
	fetzen.EmissionDirection = Enum.NormalId.Front
	fetzen.Acceleration = Vector3.new(0, -16, 0)
	local faucht: Sound? = nil
	b.mehr = function()
		local zu = b.klotz and b.klotz:GetAttribute("Feuer")
		local an = typeof(zu) == "Vector3" and b.strom
		p.CFrame = r.wurzel.CFrame * CFrame.new(0, 0, -2.2)
		if b.strom ~= b.zuendWar then
			b.zuendWar = b.strom
			zuend.Rate, zuend.Enabled = if b.guete >= 2 then 9 else 4, b.strom
		end
		if an ~= (faucht ~= nil) then
			if an then
				faucht = K.schleife("rk_brand", p, 0.7, 95, 1.35)
			else
				(faucht :: Sound):Destroy()
				faucht = nil
				K.glut(p.Position - Vector3.new(0, 0.6, 0), 5, GLUT, 1)
			end
		end
		if an then
			b.ziel, b.zielBis = zu, os.clock() + 0.4
			f.Speed = NumberRange.new(26 + n * 4, 32 + n * 4)
		end
		if fetzen.Enabled ~= an then fetzen.Enabled, fetzen.Rate = an, if an then (if b.guete >= 2 then 12 else 4) else 0 end
		if f.Enabled ~= an then f.Enabled, f.Rate = an, if an then (if b.guete >= 3 then 46 elseif b.guete == 2 then 28 else 14) else 0 end
	end
end
-- Drei Lagen Säcke; Stufe 2 mit Stahlplatten davor, Stufe 3 mit Betonkern und Kanten aus Stahl
BAU.sandsack = function(b: any)
	local z, n = b.z, b.stufe
	if n >= 3 then z.k(8.6, 2.7, 0.9, 0, 1.35, 0, BETON, STEIN) end
	for y = 0, 3 do
		local anz = if b.guete <= 1 then 3 else 6
		local w = 8.9 / anz
		for i = 1, anz do
			local x = -4.45 + (i - 0.5) * w + (if y % 2 == 0 then 0 else 0.12)
			z.k(w - 0.08, 0.74, 2.3 - y * 0.16, math.clamp(x, -4.45 + w / 2, 4.45 - w / 2), 0.37 + y * 0.74, 0, if (i + y) % 2 == 0 then SAND else SAND2, STOFF, { r = dreh(0, 0, (i * 7 + y * 5) % 5 - 2) })
		end
	end
	if n >= 2 then for i = -1, 1 do
		z.k(2.7, 2.3, 0.14, i * 2.95, 1.4, -1.22, STAHL, METALL)
		z.k(2.3, 0.3, 0.06, i * 2.95, 1.9, -1.31, b.team, METALL)
		for _, s in BEIDE do z.k(0.2, 0.2, 0.1, i * 2.95 + s * 1.15, 0.6, -1.31, SCHWARZ, METALL, { ab = 3 }) end
	end end
	if n >= 3 then for _, s in BEIDE do
		z.k(0.4, 3, 2.4, s * 4.3, 1.5, 0, DUNKEL, METALL)
		z.k(0.44, 0.3, 2.44, s * 4.3, 2.6, 0, GELB, METALL)
	end end
end
-- Niedriges Geflecht aus Draht über kurzen Pflöcken; je Stufe dichter, Stufe 3 mit Klingen
BAU.draht = function(b: any)
	local z, n = b.z, b.stufe
	for _, x in { -5.7, -1.9, 1.9, 5.7 } do
		for _, q in BEIDE do z.k(0.3, 0.56, 0.3, x, 0.28, q * 1.3, BRAUN, HOLZ) end
		z.k(0.2, 0.2, 2.7, x, 0.42, 0, BRAUN, HOLZ, { ab = 2 })
	end
	for i = 0, n + 1 do z.k(11.8, 0.09, 0.09, 0, 0.44, -1.3 + i * 2.6 / (n + 1), HELL, METALL) end
	local schritte = if b.guete >= 3 then 12 elseif b.guete == 2 then 8 else 5
	local w = 11.4 / schritte
	for i = 0, schritte - 1 do
		local x = -5.7 + (i + 0.5) * w
		for _, s in if n >= 2 then BEIDE else { if i % 2 == 0 then 1 else -1 } do
			stange(z, 0.1, Vector3.new(x - w / 2, 0.14, -1.3 * s), Vector3.new(x + w / 2, 0.5, 1.3 * s), STAHL, METALL)
			z.k(0.5, 0.08, 0.12, x, 0.34, 0.6 * s, WEISS, METALL, { ab = 2, r = dreh(0, 40 * s, 25) }) -- Stachel
			if n >= 3 then z.k(0.6, 0.06, 0.34, x, 0.42, -0.5 * s, GELB, METALL, { ab = 2, r = dreh(0, 45 * s, 20) }) end
		end
	end
	z.k(1.5, 0.34, 0.1, 0, 0.36, -1.42, b.team, METALL)
	for i = 1, 3 do z.k(0.3, 0.18, 0.06, (i - 2) * 0.42, 0.36, -1.49, if i <= n then GELB else SCHWARZ, if i <= n then NEON else METALL, { ab = 2 }) end
end
-- Teller mit rotem Licht; Stufe 2 mit Zacken, Stufe 3 größer mit zwei Lichtern. Hochgegangene verschwinden (Attribut „Weg“)
BAU.minen = function(b: any)
	local z, n = b.z, b.stufe
	local zahl = W.VON.minen.zahl[n]
	b.minen = {}
	local alle = b.fest
	for i = 1, zahl do
		local o = W.mineOrt(i, zahl)
		local ab = #alle + 1
		local d = 1.2 + n * 0.26
		local p = b.ort:VectorToObjectSpace(o)
		z.vor = CFrame.new(p)
		z.w(d, 0.26, 0, 0.13, 0, DUNKEL, METALL)
		z.w(d * 0.7, 0.16, 0, 0.32, 0, HELL, METALL)
		z.w(0.5, 0.14, 0, 0.45, 0, ROT, NEON)
		if n >= 2 then for k = 0, 3 do z.k(0.2, 0.12, 0.44, math.cos(k * PI / 2) * d * 0.5, 0.2, math.sin(k * PI / 2) * d * 0.5, HELL, METALL, { ab = 2, r = CFrame.Angles(0, -k * PI / 2 + PI / 2, 0) }) end end
		if n >= 3 then z.k(0.7, 0.08, 0.16, 0, 0.4, 0, GELB, NEON, { ab = 2 }) end
		z.w(d + 0.5, 0.05, 0, 0.03, 0, b.team, nil, { ab = 2, t = 0.35 })
		b.minen[i] = table.move(alle, ab, #alle, 1, {})
	end
	z.vor = NULL
	b.takt = function()
		local weg = tonumber(b.klotz and b.klotz:GetAttribute("Weg")) or 0
		if weg == b.wegWar then return end
		b.wegWar = weg
		for i, l in b.minen do for _, t in l do t.LocalTransparencyModifier = if math.floor(weg / 2 ^ (i - 1)) % 2 == 0 then 0 else 1 end end
	end
end

-- ---------- Versorgung ----------
-- Werkbank mit Schweißarmen: ein, zwei, drei Arme
BAU.repstation = function(b: any)
	local z, n = b.z, b.stufe
	fuss(b, 4.8, 4.8, 0.6)
	z.k(3, 2, 2.6, 0, 1.6, 0.6, DUNKEL, METALL)
	z.k(3.2, 0.3, 2.8, 0, 2.7, 0.6, b.team, METALL)
	z.k(1.9, 1.2, 0.1, 0, 1.6, -0.74, GRUEN, NEON)
	z.k(0.34, 0.9, 0.14, 0, 1.6, -0.8, WEISS, nil, { ab = 2, r = dreh(0, 0, 40) }) -- Schraubenschlüssel auf dem Schild
	z.k(0.8, 0.34, 0.14, -0.3, 1.95, -0.8, WEISS, nil, { ab = 2, r = dreh(0, 0, 40) })
	b.arme = {}
	for i = 1, n do
		local w = (i - (n + 1) / 2) * 1.5
		local g = WZ.gruppe(b, CFrame.new(w, 2.8, 0.4))
		g.w(0.8, 0.4, 0, 0.1, 0, SCHWARZ, METALL)
		stange(g, 0.34, Vector3.new(0, 0.2, 0), Vector3.new(0, 1.7, 0.5), GELB, METALL)
		stange(g, 0.26, Vector3.new(0, 1.7, 0.5), Vector3.new(0, 1.2, -1.3), GELB, METALL)
		g.ball(0.46, 0, 1.7, 0.5, STAHL, METALL)
		g.ball(0.34, 0, 1.1, -1.4, rgb(255, 244, 200), NEON)
		b.arme[i] = { g = g, x = w }
	end
	b.takt = function(_dt: number, jetzt: number)
		local arbeitet = b.strom and b.klotz and typeof(b.klotz:GetAttribute("Feuer")) == "Vector3"
		if arbeitet and jetzt >= (b.schweissAb or 0) then
			b.schweissAb = jetzt + 0.35 + math.random() * 0.5
			local a = b.arme[math.random(#b.arme)]
			K.funken(a.g.wurzel.CFrame:PointToWorldSpace(Vector3.new(0, 1, -1.4)), nil, 5, rgb(170, 210, 255))
			K.ton("fx_funke", K.streu(0.15), 0.25, b.ort.Position, 40)
		end
		for i, a in b.arme do a.g.setzen(CFrame.new(a.x, 2.8, 0.4) * CFrame.Angles(0, if arbeitet then math.sin(jetzt * (5 + i)) * 0.7 else (i - 2) * 0.2, 0)) end
	end
end
-- Offene Kiste mit Magazinen; je Stufe eine Lage mehr
BAU.munition = function(b: any)
	local z, n = b.z, b.stufe
	z.k(3, 0.24, 3, 0, 0.12, 0, BRAUN, HOLZ)
	z.k(2.6, 1, 2, 0, 0.74, 0, OLIV, METALL)
	z.k(2.7, 0.18, 2.1, 0, 0.9, 0, b.team, METALL)
	for _, s in BEIDE do z.k(0.2, 1.1, 2.1, s * 1.2, 0.76, 0, STAHL, METALL) end
	for i = 1, 3 do z.k(0.3, 0.2, 0.08, (i - 2) * 0.42, 0.6, -1.04, if i <= n then GELB else SCHWARZ, if i <= n then NEON else METALL, { ab = 2 }) end
	z.k(2.6, 0.2, 1.8, 0, 1.75, 1.15, OLIV, METALL, { r = dreh(-66, 0, 0) }) -- Deckel
	for lage = 1, n do
		for i = -1, 1 do
			z.k(0.5, 0.42, 1.2, i * 0.72, 1.25 + lage * 0.36, -0.1, if lage % 2 == 1 then DUNKEL else SCHWARZ, METALL)
			for k = 0, 1 do z.l(0.2, 0.4, i * 0.72, 1.3 + lage * 0.36, -0.8 + k * 0.1, KUPFER, METALL, { ab = 2 }) end
		end
	end
end
-- Säule mit grünem Licht und Schläuchen; je Stufe ein Leuchtring mehr
BAU.heilung = function(b: any)
	local z, n = b.z, b.stufe
	fuss(b, 3, 3, 0.5)
	z.w(1.7, 2.6, 0, 1.9, 0, WEISS, METALL)
	z.w(1.2, 0.5, 0, 3.4, 0, STAHL, METALL)
	z.ball(1, 0, 3.7, 0, GRUEN, NEON)
	for i = 1, n do z.w(1.84, 0.26, 0, 0.9 + i * 0.62, 0, GRUEN, NEON) end
	for i = 0, 2 do
		z.vor = CFrame.Angles(0, i * 2 * PI / 3, 0)
		z.k(0.7, 1.3, 0.5, 0, 1.3, -1.05, b.team, METALL)
		stange(z, 0.14, Vector3.new(0, 1.8, -1.15), Vector3.new(0.5, 2.9, -0.8), SCHWARZ, METALL, { ab = 2 })
	end
	z.vor = NULL
	local g = WZ.gruppe(b, CFrame.new(0, 2.6, 0))
	WZ.ring(g, 12, 1.25, 0.1, 0.1, 0, GRUEN, NEON, { ab = 2, t = 0.3 })
	b.takt = function(_dt: number, jetzt: number)
		local heilt = b.strom and b.klotz and b.klotz:GetAttribute("Feuer") ~= nil
		g.setzen(CFrame.new(0, if heilt then 0.9 + (jetzt * 1.6) % 2.6 else 2.6, 0))
	end
end
-- Drohne mit Auge und Rotoren: vier, vier mit Schutzringen, sechs
BAU.drohne = function(b: any)
	local z, n = b.z, b.stufe
	local g = WZ.gruppe(b, CFrame.new(0, 0.9, 0))
	g.schale(1.9, 1, 1.9, 0, 0, 0, b.teamDunkel, METALL)
	g.schale(1.3, 0.6, 1.3, 0, 0.4, 0, HELL, METALL)
	g.ball(0.7, 0, -0.35, -0.5, ROT, NEON)
	g.w(1.96, 0.1, 0, 0, 0, b.team, NEON)
	local anz = if n >= 3 then 6 else 4
	b.rotor = {}
	for i = 0, anz - 1 do
		local w = (i + 0.5) / anz * 2 * PI
		local x, q = math.cos(w) * 1.4, math.sin(w) * 1.4
		stange(g, 0.2, Vector3.new(x * 0.5, 0.1, q * 0.5), Vector3.new(x, 0.35, q), STAHL, METALL)
		g.w(0.3, 0.4, x, 0.45, q, SCHWARZ, METALL)
		g.w(1.05, 0.05, x, 0.68, q, HELL, nil, { t = 0.45 })
		if n >= 2 then
			g.vor = CFrame.new(x, 0.6, q)
			WZ.ring(g, 8, 0.52, 0.12, 0.08, 0, GELB, METALL, { ab = 2 })
			g.vor = NULL
		end
	end
	if z then z.k(0.1, 0.1, 0.1, 0, 0.9, 0, SCHWARZ) end
	-- Suchstrahl: ein dünner Lichtfächer vom Auge zum Boden, der hin und her streicht
	local strahl: Beam? = nil
	local unten: Attachment? = nil
	if b.guete >= 2 and b.klotz then
		local o = WZ.ort(b, 0, 0.5, 0)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = o, o
		local s = Instance.new("Beam")
		s.Name = "Suchstrahl"
		s.Attachment0, s.Attachment1 = a0, a1
		s.FaceCamera = true
		s.Width0, s.Width1 = 0.2, 3.4
		s.Segments = 1
		s.LightEmission, s.LightInfluence = 1, 0
		s.Color = ColorSequence.new(b.team :: Color3)
		s.Transparency = FX.zahl(0.55, 0.85, 1)
		s.Parent = o
		strahl, unten = s, a1
	end
	-- Rotorblätter: Balken, die über den hellen Scheiben kreisen (nur auf „Hoch“)
	local blaetter: { any } = {}
	if b.guete >= 3 then
		for i = 0, anz - 1 do
			local w = (i + 0.5) / anz * 2 * PI
			local t = g.k(1, 0.05, 0.12, math.cos(w) * 1.4, 0.73, math.sin(w) * 1.4, SCHWARZ, METALL)
			local halt = t and t:FindFirstChild("Halt")
			if halt then table.insert(blaetter, { halt = halt, c0 = halt.C0, s = if i % 2 == 0 then 1 else -1 }) end
		end
	end
	local surrt: Sound? = nil
	b.weg = function() if surrt then surrt:Destroy() end end
	b.mehr = function(jetzt: number)
		for _, q in blaetter do q.halt.C0 = q.c0 * CFrame.Angles(0, jetzt * 23 * q.s, 0) end
		if unten then unten.Position = Vector3.new(math.sin(jetzt * 0.9) * 5, -b.ort.Position.Y - 0.4, -4 + math.cos(jetzt * 0.6) * 4) end
		if strahl and strahl.Enabled ~= b.strom then strahl.Enabled = b.strom end
		if not surrt and b.klotz and jetzt >= (b.surrAb or 0) then
			b.surrAb = jetzt + 3
			surrt = K.schleife("fx_surren", g.wurzel, 0.16, 48, 0.8)
		end
	end
	b.takt = function(_dt: number, jetzt: number)
		b.mehr(jetzt)
		g.setzen(CFrame.new(0, 0.9 + math.sin(jetzt * 1.7 + b.saat * 6) * 0.25, 0) * CFrame.Angles(math.sin(jetzt) * 0.06, jetzt * 0.5, math.cos(jetzt * 0.8) * 0.06))
	end
end

-- ---------- Kästen am Kern (Verbesserungen für das ganze Team) ----------
local function kasten(b: any, farbe: Color3)
	local z = b.z
	z.k(2.6, 0.3, 2.6, 0, 0.15, 0, BETON, STEIN)
	z.k(2.4, 0.9, 2.4, 0, 0.7, 0, DUNKEL, METALL)
	z.k(2.5, 0.16, 2.5, 0, 1.2, 0, farbe, METALL)
	for _, s in BEIDE do for i = 1, 3 do z.k(0.08, 0.24, 0.42, s * 1.24, 0.7, (i - 2) * 0.56, if i <= b.stufe then GELB else SCHWARZ, if i <= b.stufe then NEON else METALL, { ab = 2 }) end end
end
-- Stapel aus Stahlplatten und Ziegeln
BAU.mauer = function(b: any)
	local z = b.z
	kasten(b, b.team)
	for i = 1, b.stufe do
		local y = 1.02 + i * 0.56
		z.k(2.2 - (i % 2) * 0.24, 0.5, 2.2 - (i % 2) * 0.24, 0, y, 0, if i == 2 then rgb(168, 84, 60) else STAHL, if i == 2 then Enum.Material.Brick else METALL)
		for _, s in BEIDE do z.k(0.24, 0.2, 0.24, s * 0.8, y + 0.2, -0.8, SCHWARZ, METALL, { ab = 3 }) end
	end
end
-- Trommel mit Patronen und Kurbel
BAU.nachladen = function(b: any)
	local z, n = b.z, b.stufe
	kasten(b, KUPFER)
	z.q(1.5, 1.1, 0, 2, 0, STAHL, METALL)
	local anz = 3 + n * 2
	for i = 1, anz do
		local w = i / anz * 2 * PI
		z.q(0.3, 1.5, 0, 2 + math.cos(w) * 0.52, math.sin(w) * 0.52, KUPFER, METALL)
	end
	z.q(1.6, 0.16, 0, 2, 0, b.team, NEON)
	if n >= 2 then for _, s in BEIDE do z.k(0.2, 1.5, 0.5, s * 0.95, 1.9, 0, DUNKEL, METALL) end end
	if n >= 3 then z.k(2, 0.16, 0.6, 0, 2.88, 0, GELB, METALL) end
end
-- Schrottwürfel, je Stufe einer mehr, der letzte glänzt
BAU.schrott = function(b: any)
	local z, n = b.z, b.stufe
	kasten(b, GELB)
	local orte: { { number } } = { { -0.55, 1.68, -0.3 }, { 0.6, 1.68, 0.35 }, { 0, 2.5, 0 } }
	for i = 1, n do
		local o = orte[i]
		z.k(0.96, 0.86, 0.96, o[1], o[2], o[3], if i == 3 then GELB else KUPFER, METALL, { r = dreh(0, i * 24, 0), g = 0.1 })
		z.k(0.5, 0.3, 0.1, o[1], o[2] + 0.1, o[3] - 0.55, HELL, METALL, { ab = 2, r = dreh(0, i * 24, 18) })
	end
	z.k(0.24, 1.5, 0.24, -1, 1.9, 1, STAHL, METALL)
	z.k(1.4, 0.2, 0.2, -0.4, 2.7, 1, STAHL, METALL)
end
-- Regal mit Tonnen: eine, zwei, vier
BAU.hoflager = function(b: any)
	local z, n = b.z, b.stufe
	kasten(b, BLAU)
	local l = if n == 1 then { { 0, 0 } } elseif n == 2 then { { -0.55, 0 }, { 0.55, 0 } } else { { -0.55, -0.55 }, { 0.55, -0.55 }, { -0.55, 0.55 }, { 0.55, 0.55 } }
	for i, o in l do
		z.w(0.96, 1.4, o[1], 1.98, o[2], if i % 2 == 0 then b.team else BLAU, METALL)
		z.w(1, 0.12, o[1], 2.3, o[2], HELL, METALL, { ab = 2 })
		z.w(0.8, 0.06, o[1], 2.7, o[2], SCHWARZ, METALL, { ab = 2 })
	end
end

-- Langes Fernrohr auf einem Drehkranz: mit jeder Stufe ein Auszug länger, vorn die Linse in der Teamfarbe
BAU.reichweite = function(b: any)
	local z, n = b.z, b.stufe
	kasten(b, b.team)
	z.w(1.1, 0.24, 0, 1.4, 0, STAHL, METALL)
	for _, s in BEIDE do z.k(0.16, 1.1, 0.4, s * 0.46, 1.95, 0.1, DUNKEL, METALL) end
	local kipp = CFrame.new(0, 2.35, 0) * CFrame.Angles(0.2, 0, 0)
	local function rohr(dick: number, lang: number, vorn: number, farbe: Color3, stoff: Enum.Material?)
		local o = kipp * CFrame.new(0, 0, -vorn)
		z.k(dick, dick, lang, o.X, o.Y, o.Z, farbe, stoff or METALL, { r = kipp.Rotation, g = 0.12 })
	end
	rohr(0.74, 1.2, -0.3, OLIV)
	rohr(0.5, 0.24, -0.98, SCHWARZ)
	local ende = 0.3
	for i = 1, n do
		local dick = 0.68 - i * 0.09
		rohr(dick, 0.42, ende + 0.21, if i % 2 == 1 then STAHL else OLIV)
		rohr(dick + 0.1, 0.1, ende + 0.42, KUPFER)
		ende += 0.44
	end
	rohr(0.72 - n * 0.06, 0.14, ende + 0.05, SCHWARZ)
	rohr(0.5 - n * 0.06, 0.08, ende + 0.13, b.team, NEON)
end

for _, q in W.LISTE do
	if q.art == "rakete" then continue end
	Basenbild.PLAN[q.id] = { bauen = BAU[q.id], nah = if q.gr.Y > 1 then 130 else 80, luft = q.luft ~= nil }
end

-- ---------- Bild fürs Menü ----------
-- Dasselbe Modell wie im Feld, in der Farbe des eigenen Teams. Steht um 0/0/0
function KB.bild(id: string, stufe: number, team: number): Model
	local m = Instance.new("Model")
	m.Name = "Ware"
	local T = Bau.farbe(D.TEAMFARBEN[team + 1][1])
	local b = Basenbild.entwurf(m, T, stufe, 2)
	Basenbild.PLAN[id].bauen(b)
	for _, t in m:GetDescendants() do
		if t:IsA("ParticleEmitter") then t:Destroy() elseif t:IsA("BasePart") then t.Anchored = true end
	end
	return m
end

-- ---------- Ereignisse vom Server („rk_ware“) ----------
-- was: moerser, mine, munition, taeusch, stoerung, kuppelweg – dazu pos, bau, team.
local granateFliegt: (Vector3, Vector3, number) -> ()
local moerserOrt = FX.reihum(3, function(): Part
	local p = FX.teil("Moerserschlag")
	p.Transparency = 1
	p.Size = Vector3.new(1, 0.2, 1)
	FX.strahler(p, "Moerserfeuer", FX.FEUER, 0.2, 14, 10, FX.zahl(0.9, 1.7, 0.4), FX.zahl(0, 0.4, 1), rgb(255, 190, 100), 0.9)
	local r = FX.strahler(p, "Moerserring", FX.RAUCH, 1.1, 7, 4, FX.zahl(0.5, 1.3, 1.9), FX.zahl(0.4, 0.65, 1), rgb(206, 202, 196), 0)
	r.Shape = Enum.ParticleEmitterShape.Cylinder
	r.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	r.EmissionDirection = Enum.NormalId.Top
	r.Acceleration = Vector3.new(0, 5, 0)
	r.Drag = 2
	p.Parent = FX.ordner()
	return p
end, FX.da)
local granaten: { any } = {}
local granatTeil = FX.reihum(4, function(): Part
	local p = FX.teil("Moersergranate", Enum.PartType.Ball, METALL)
	p.Size = Vector3.new(0.8, 0.8, 0.8)
	p.Color = OLIV
	p.Transparency = 1
	p.Parent = FX.ordner()
	return p
end, FX.da)
function granateFliegt(von: Vector3, nach: Vector3, sek: number)
	table.insert(granaten, { teil = granatTeil(), von = von, nach = nach, ab = os.clock(), sek = sek })
end
local EREIGNIS: { [string]: (any) -> () } = {
	moerser = function(e)
		local b = if e.bau then Basenbild.bauten[e.bau] else nil
		local aus = CFrame.new(e.pos + Vector3.new(0, 4.4, 0))
		if b and b.rohrOrt then
			b.stoss, b.schussAb, b.granateDa = 1, os.clock(), nil
			b.lauf = (b.lauf or 0) % #b.muendungen + 1
			aus = b.rohrOrt.CFrame * CFrame.new(b.muendungen[b.lauf], 2.9, 0)
		end
		-- Dumpfer Schlag, Stichflamme und ein Ring aus Rauch, der aus dem Rohr steigt; die Säcke stauben
		local p = moerserOrt()
		p.CFrame = aus
		FX.ausstossen(p, "Moerserfeuer", 5)
		FX.ausstossen(p, "Moerserring", 12)
		K.dampf(e.pos + Vector3.new(0, 0.5, 0), nil, 5, rgb(196, 176, 146))
		Effekte.blitzlicht(aus.Position, GLUT, 14, 0.15)
		Ton.ton("rk_klein", 0.75, 0.6, e.pos, 170)
		K.ton("fx_schwer", 0.7, 0.5, e.pos, 90)
		-- Man sieht die Granate steigen und kurz vor dem Einschlag wieder fallen
		if typeof(e.nach) == "Vector3" then granateFliegt(aus.Position, e.nach, tonumber(e.sek) or 1.9) end
	end,
	munition = function(e)
		Effekte.ring(e.pos + Vector3.new(0, 0.4, 0), GELB, 10, 0.4)
		Ton.ton("rk_klack", 1.2, 0.6, e.pos, 60)
		K.funken(e.pos + Vector3.new(0, 2, 0), nil, 6, KUPFER)
	end,
	mine = function(e)
		-- Eigen: ein Dreckkegel nach oben, Schrauben und Splitter ringsum (der Knall selbst kommt mit der Explosion des Servers)
		Rkknall.truemmer(e.pos, 0.6, 5, { DUNKEL, HELL, ROT })
		Rkknall.krater(e.pos, 2.6, 2.5)
		K.ton("fx_schwer", 1.3, 0.5, e.pos, 90)
	end,
	taeusch = function(e)
		-- Das Blech scheppert und fliegt in Fetzen
		Rkknall.truemmer(e.pos + Vector3.new(0, 4, 0), 1, 9, { HELL, BRAUN, DUNKEL })
		K.ton("fx_blech", 0.7, 0.7, e.pos, 160)
	end,
	stoerung = function(e)
		Effekte.ring(e.pos + Vector3.new(0, 0.6, 0), rgb(190, 120, 255), 70, 0.8)
		Ton.ton("rk_blitz", 0.6, 0.8, e.pos, 240)
	end,
	kuppelweg = function(e)
		KB.kuppelTreffer(e.pos, nil, true)
		Effekte.ring(e.pos + Vector3.new(0, 1, 0), BLAU, 60, 0.6)
		K.ton("fx_glas", 0.6, 0.6, e.pos, 160)
	end,
}
function KB.ereignis(e: any)
	if type(e.was) ~= "string" or typeof(e.pos) ~= "Vector3" then return end
	local f = EREIGNIS[e.was]
	if f then f(e) end
	for _, h in KB.beiWare[e.was] or {} do h(e) end
end
KB.RAKETEN = Raketenbild.ART

-- ---------- Schutzkuppel: sichtbar nur im Augenblick des Treffers ----------
-- Sie hält Schaden von den Bauten ab. Schlägt nahe einer Basis mit geladener Kuppel etwas ein, schimmert ihre Haut dort kurz auf; bricht sie, zerfällt der Schimmer
KB.KUPPELWEIT = 34
local haut = FX.reihum(3, function(): Part
	local p = FX.teil("Kuppelhaut", Enum.PartType.Ball, Enum.Material.ForceField)
	p.Color = BLAU
	p.Transparency = 1
	p.Parent = FX.ordner()
	return p
end, FX.da)
function KB.kuppelTreffer(mitte: Vector3, wo: Vector3?, bricht: boolean?)
	local p = haut()
	local g = if wo then 20 else KB.KUPPELWEIT * 2
	p.CFrame = CFrame.new(wo or mitte)
	p.Size = Vector3.new(g, g, g)
	p.Transparency = if bricht then 0.2 else 0.35
	TweenService:Create(p, TweenInfo.new(if bricht then 0.9 else 0.5, Enum.EasingStyle.Sine), { Transparency = 1, Size = Vector3.new(g, g, g) * (if bricht then 1.12 else 1.3) }):Play()
end
-- Ruft Raketenbild.luau bei jedem Einschlag
local function einschlag(pos: Vector3)
	for k, b in Basenbild.bauten do
		if b.art == "kuppel" and b.strom and k:GetAttribute("Schirm") == true and (b.ort.Position - pos).Magnitude < 75 then
			b.schubs = 1
			KB.kuppelTreffer(pos, pos + Vector3.new(0, 1, 0))
			if K.darf("kuppel", 0.4) then K.ton("fx_glas", 1.1, 0.4, pos, 110) end
			return
		end
	end
end
-- Fliegende Mörsergranaten: steil hinauf, kurz vor dem Warnkreis wieder herab
function KB.takt()
	local jetzt = os.clock()
	for i = #granaten, 1, -1 do
		local q = granaten[i]
		local x = (jetzt - q.ab) / q.sek
		if x >= 1 then
			q.teil.Transparency = 1
			table.remove(granaten, i)
		else
			q.teil.Transparency = 0
			q.teil.CFrame = CFrame.new(q.von:Lerp(q.nach, x) + Vector3.new(0, 46 * 4 * x * (1 - x), 0))
		end
	end
end
Raketenbild.beiEinschlag = einschlag
Basenbild.jeBild = KB.takt

return KB
