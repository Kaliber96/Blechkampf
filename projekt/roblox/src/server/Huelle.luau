--!strict
--!native
-- Hüllen (Wunsch des Besitzers: „alles was grafisch zu sehen ist soll auch eine Hitbox haben“).
-- Laternen, Bäume, Automaten, Rohre, Vordächer … waren bisher reine Zierde: Man lief hindurch und schoss hindurch. Dieses Modul sieht sich die
-- fertig gebaute Karte an und stellt in jedes Ding, das mehr als 0,6 Studs in den Raum ragt, feste unsichtbare Körper („Huelle“).
--   * Eine Hülle ist die genaue Form eines sichtbaren Teils oder ein Kasten um mehrere. Sie steht nirgends mehr als 0,25 über das Sichtbare hinaus.
--   * Sie hat Farbe und Stoff des Dings: Einschläge sehen aus wie auf dem Ding selbst.
--   * Alles wird aus den gebauten Teilen gerechnet. Wer neue Zierde baut, muss hier nichts eintragen.
--   * Durchlässig bleiben: was höchstens 0,6 vorsteht (die Wand dahinter fängt die Kugel), Pflanzen, Feuer und Lichtbilder, dünne Kabel hoch oben,
--     Bewegtes (dreht sich nur beim Spieler, siehe client/Leben.luau) und alles hinter der Außenmauer. Die Namen stehen in HU.AUSNAHMEN.
--   * Auf „Niedrig“ und „Mittel“ lässt Leistung.luau kleine Zierde weg. Damit niemand an Unsichtbares stößt, bekommen je Hülle so viele Teile das
--     Attribut „Huelle“ (= bleibt immer stehen), dass überall an ihr etwas zu sehen ist – und kein Teil mehr.
-- Gleiche Karte = gleiche Hüllen (kein Zufall).
local Takt = require(game:GetService("ReplicatedStorage").Shared.Takt)
local Netzform = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Form"))
local HU = {}

HU.NAME = "Huelle"
HU.ZEICHEN = "Huelle"
HU.GRENZE = 0.6 -- bis hierhin darf etwas vorstehen, ohne eine Hülle zu brauchen
HU.UEBERSTAND = 0.25 -- so weit darf eine Hülle höchstens über das Sichtbare hinausragen
HU.LAUF_UNTEN, HU.LAUF_OBEN = 0.6, 5.2 -- was dazwischen liegt, sperrt Läufer (wie in Karten.netzBauen)
HU.STUFE = 0.3 -- eine Hülle schon ab hier: Aus einer flachen schaut das Geröll noch heraus, Bots gehen lieber darum herum

local GESUCHT = 0.602 -- GRENZE mit einem Hauch Spiel für das Rechnen mit Kommazahlen
local GEDECKT = 0.55 -- so nah liegt am Ende an jedem Punkt eines Dings eine Hülle, eine Wand oder der Boden
local SCHRITT = 0.45 -- Abstand der Messpunkte
local ERLAUBT = HU.UEBERSTAND - 0.045 -- Überstand beim groben Rechnen an Punkten. Genau nachgemessen wird am Ende mit dem vollen Wert (siehe stehtVor)
local ZELLE = 4
local NAH = 0.75 -- so nah muss an jeder Stelle einer Hülle auch auf „Niedrig“ etwas zu sehen sein

-- Bleibt dieses Teil auf „Mittel“ und „Niedrig“ von selbst stehen? (dieselbe Regel wie ueberfluessig() in client/Leistung.luau)
local function bleibt(t: BasePart): boolean
	if t.CanCollide ~= false or t.CanQuery ~= false then return true end
	local name, eltern = t.Name, t.Parent
	local ding = if eltern then eltern.Name else ""
	if name == "Fassade" or name == "Innenschmuck" or ding == "Zuschauer" or ding == "Flieger" then return false end -- auf „Niedrig“ ganz weg
	local g = t.Size
	local lang = math.max(g.X, g.Y, g.Z)
	if name == "Detail" and lang < 0.75 then return false end
	return lang >= 3.2 or t.Material == Enum.Material.Neon or (ding == "Statue" and lang >= 0.5)
end

-- Durchlässig trotz Größe, mit Grund
HU.AUSNAHMEN = {
	Halm = "Gras", Farnwedel = "Gras", Stiel = "Blume", Bluete = "Blume", Topfbluete = "Blume", Bambusblatt = "Blatt", Laub = "Blatt", Blatt = "Blatt", Palmwedel = "Blatt",
	Waesche = "Stoff",
	Feuer = "Feuer", Opferfeuer = "Feuer", Flamme = "Feuer",
} :: { [string]: string }

-- Kein Ding, sondern Licht
local LICHT: { [string]: boolean } = { Lichthof = true, PortalStrahl = true, Luft = true, Horizontglut = true, Sperre = true }

local KASTEN, WALZE, KUGEL, KEIL = 1, 2, 3, 4
local abs, max, min, sqrt, floor, ceil, sin, cos, PI = math.abs, math.max, math.min, math.sqrt, math.floor, math.ceil, math.sin, math.cos, math.pi

-- Form eines Teils in Zahlen: Mitte, drei Achsen (r u b), halbe Maße (a b c), halber Umriss in Weltachsen (ex ey ez)
type Form = {
	art: number,
	x: number, y: number, z: number,
	rx: number, ry: number, rz: number,
	ux: number, uy: number, uz: number,
	bx: number, by: number, bz: number,
	a: number, b: number, c: number,
	ex: number, ey: number, ez: number,
	s: number, -- Keil: Länge der Schräge
	marke: number,
	teil: BasePart?,
	steht: boolean?, -- auf „Niedrig“ zu sehen (von selbst oder durch das Kennzeichen)
}

local function umriss(f: Form)
	if f.art == KUGEL then
		f.ex, f.ey, f.ez = f.a, f.a, f.a
	elseif f.art == WALZE then
		f.ex = abs(f.rx) * f.a + f.b * sqrt(max(0, 1 - f.rx * f.rx))
		f.ey = abs(f.ry) * f.a + f.b * sqrt(max(0, 1 - f.ry * f.ry))
		f.ez = abs(f.rz) * f.a + f.b * sqrt(max(0, 1 - f.rz * f.rz))
	else
		f.ex = abs(f.rx) * f.a + abs(f.ux) * f.b + abs(f.bx) * f.c
		f.ey = abs(f.ry) * f.a + abs(f.uy) * f.b + abs(f.by) * f.c
		f.ez = abs(f.rz) * f.a + abs(f.uz) * f.b + abs(f.bz) * f.c
	end
end

local function formVon(t: BasePart): Form
	local cf, g = t.CFrame, t.Size
	local r, u, l, p = cf.RightVector, cf.UpVector, cf.LookVector, cf.Position
	local art = KASTEN
	if t:IsA("Part") then
		local s = t.Shape
		if s == Enum.PartType.Cylinder then art = WALZE elseif s == Enum.PartType.Ball then art = KUGEL elseif s == Enum.PartType.Wedge then art = KEIL end
	elseif t.ClassName == "WedgePart" then
		art = KEIL
	end
	local a, b, c = g.X / 2, g.Y / 2, g.Z / 2
	if art == KUGEL then
		a = min(a, b, c)
		b, c = a, a
	elseif art == WALZE then
		b = min(b, c)
		c = b
	end
	local f: Form = {
		art = art, x = p.X, y = p.Y, z = p.Z,
		rx = r.X, ry = r.Y, rz = r.Z, ux = u.X, uy = u.Y, uz = u.Z, bx = -l.X, by = -l.Y, bz = -l.Z,
		a = a, b = b, c = c, ex = 0, ey = 0, ez = 0, s = sqrt(b * b + c * c), marke = 0, teil = t,
	}
	umriss(f)
	return f
end

-- Fertige Formen (shared/Form.luau) füllen ihren Kasten nicht aus: Eine Baumkrone hat keine Ecken, ein Kristall ist oben dünn. So weit reicht das Sichtbare
-- wirklich (in Studio mit Strahlen ausgemessen), als Anteil der halben Maße: Mitte in der Höhe, halbe Höhe, halbe Breite; rund = aufrechte Walze
type Schicht = { y: number, h: number, r: number, rund: boolean, mittel: boolean? }
HU.SCHICHTEN = {
	[Netzform.NETZE.stachel.id] = { { y = -0.35, h = 0.5, r = 0.55, rund = true }, { y = 0.3, h = 0.15, r = 0.37, rund = true }, { y = 0.57, h = 0.13, r = 0.18, rund = true }, { y = 0.84, h = 0.16, r = 0.07, rund = true } },
	[Netzform.NETZE.fels.id] = { { y = -0.04, h = 0.5, r = 0.87, rund = true, mittel = true }, { y = 0.6, h = 0.15, r = 0.66, rund = true, mittel = true }, { y = 0.87, h = 0.12, r = 0.3, rund = true, mittel = true }, { y = -0.68, h = 0.14, r = 0.64, rund = true, mittel = true } },
	[Netzform.NETZE.kegel.id] = { { y = -0.67, h = 0.33, r = 0.84, rund = true }, { y = 0, h = 0.34, r = 0.53, rund = true }, { y = 0.64, h = 0.3, r = 0.24, rund = true } },
	[Netzform.NETZE.wolke.id] = { { y = -0.05, h = 0.42, r = 0.86, rund = true }, { y = 0.485, h = 0.125, r = 0.6, rund = true }, { y = -0.61, h = 0.15, r = 0.6, rund = true } },
} :: { [string]: { Schicht } }
-- mehr: etwas breiter gerechnet, für die Frage „ist alles davon gedeckt?“ – dort zählt die äußerste Beule, beim Überstand dagegen der mittlere Umriss
local MEHR = 1.09
local function formen(t: BasePart, mehr: number?): { Form }
	local ganz = formVon(t)
	local netz = t:FindFirstChildOfClass("SpecialMesh")
	local schichten = if netz then HU.SCHICHTEN[netz.MeshId] else nil
	if not schichten then return { ganz } end
	local l: { Form } = {}
	for _, s in schichten do
		local f = table.clone(ganz)
		local v = ganz.b * s.y
		f.x, f.y, f.z = ganz.x + ganz.ux * v, ganz.y + ganz.uy * v, ganz.z + ganz.uz * v
		if s.rund then -- Walze: Ihre Achse ist r, also zeigt r nach oben
			f.art = WALZE
			f.rx, f.ry, f.rz, f.ux, f.uy, f.uz = ganz.ux, ganz.uy, ganz.uz, -ganz.rx, -ganz.ry, -ganz.rz
			f.a, f.b = ganz.b * s.h, (if s.mittel then sqrt(ganz.a * ganz.c) * (mehr or 1) else min(ganz.a, ganz.c)) * s.r
			f.c = f.b
		else
			f.a, f.b, f.c = ganz.a * s.r, ganz.b * s.h, ganz.c * s.r
		end
		umriss(f)
		table.insert(l, f)
	end
	return l
end

-- Wie weit liegt ein Punkt vor einer Form, senkrecht zu ihren Flächen gemessen (negativ = darin)
local function tief(f: Form, x: number, y: number, z: number): number
	local dx, dy, dz = x - f.x, y - f.y, z - f.z
	local art = f.art
	if art == KUGEL then return sqrt(dx * dx + dy * dy + dz * dz) - f.a end
	local qx = abs(dx * f.rx + dy * f.ry + dz * f.rz) - f.a
	local qy, qz = dx * f.ux + dy * f.uy + dz * f.uz, dx * f.bx + dy * f.by + dz * f.bz
	if art == WALZE then return max(qx, sqrt(qy * qy + qz * qz) - f.b) end
	local v = max(qx, abs(qy) - f.b, abs(qz) - f.c)
	if art == KEIL then v = max(v, (qy * f.c - qz * f.b) / f.s) end
	return v
end

-- Liegt der Punkt im Inneren einer dieser Hüllen? (Schummel-Schutz: Karten.imMauerwerk)
function HU.darin(liste: { Form }, p: Vector3): boolean
	local x, y, z = p.X, p.Y, p.Z
	for _, f in liste do
		if abs(x - f.x) < f.ex and abs(z - f.z) < f.ez and abs(y - f.y) < f.ey and tief(f, x, y, z) < 0 then return true end
	end
	return false
end

-- Echter Abstand eines Punktes zu einer Form (0 = darin)
local function weit(f: Form, x: number, y: number, z: number): number
	local dx, dy, dz = x - f.x, y - f.y, z - f.z
	local art = f.art
	if art == KUGEL then return max(0, sqrt(dx * dx + dy * dy + dz * dz) - f.a) end
	local u = max(0, abs(dx * f.rx + dy * f.ry + dz * f.rz) - f.a)
	local qy, qz = dx * f.ux + dy * f.uy + dz * f.uz, dx * f.bx + dy * f.by + dz * f.bz
	if art == WALZE then
		local v = max(0, sqrt(qy * qy + qz * qz) - f.b)
		return sqrt(u * u + v * v)
	end
	local v, w = max(0, abs(qy) - f.b), max(0, abs(qz) - f.c)
	if art == KEIL and qy * f.c - qz * f.b > 0 then
		-- über der Schräge: nächster Punkt auf ihr
		local ly, lz = 2 * f.b, 2 * f.c
		local s = max(0, min(1, ((qy + f.b) * ly + (qz + f.c) * lz) / (ly * ly + lz * lz)))
		v, w = qy + f.b - s * ly, qz + f.c - s * lz
	end
	return sqrt(u * u + v * v + w * w)
end

-- Messpunkte auf der Oberfläche einer Form: x, y, z hintereinander in einer Liste
local function punkte(f: Form, schritt: number, hoechst: number): { number }
	local l: { number } = {}
	local n = 0
	local function gib(a: number, b: number, c: number)
		l[n + 1] = f.x + a * f.rx + b * f.ux + c * f.bx
		l[n + 2] = f.y + a * f.ry + b * f.uy + c * f.by
		l[n + 3] = f.z + a * f.rz + b * f.uz + c * f.bz
		n += 3
	end
	local A, B, C = f.a, f.b, f.c
	if f.art == KUGEL then
		local nw = max(3, min(hoechst, ceil(PI * A / schritt)))
		gib(0, A, 0)
		gib(0, -A, 0)
		for i = 1, nw - 1 do
			local w = PI * i / nw
			local r = A * sin(w)
			local m = max(4, min(hoechst * 2, ceil(2 * PI * r / schritt)))
			for j = 0, m - 1 do
				local v = 2 * PI * j / m
				gib(r * cos(v), A * cos(w), r * sin(v))
			end
		end
		return l
	end
	local na = max(1, min(hoechst, ceil(2 * A / schritt)))
	if f.art == WALZE then
		local m = max(8, min(hoechst * 3, ceil(2 * PI * B / schritt)))
		for i = 0, na do
			local a = -A + 2 * A * i / na
			for j = 0, m - 1 do
				local v = 2 * PI * j / m
				gib(a, B * cos(v), B * sin(v))
			end
		end
		local ringe = min(hoechst, floor(B / schritt))
		for s = -1, 1, 2 do
			gib(A * s, 0, 0)
			for k = 1, ringe do
				local r = B * k / (ringe + 1)
				local q = max(6, min(hoechst * 3, ceil(2 * PI * r / schritt)))
				for j = 0, q - 1 do
					local v = 2 * PI * j / q
					gib(A * s, r * cos(v), r * sin(v))
				end
			end
		end
		return l
	end
	local nb, nc = max(1, min(hoechst, ceil(2 * B / schritt))), max(1, min(hoechst, ceil(2 * C / schritt)))
	local keil = f.art == KEIL
	for i = 0, na do
		local a = -A + 2 * A * i / na
		local rand = i == 0 or i == na
		for j = 0, nb do
			local b = -B + 2 * B * j / nb
			for k = 0, nc do
				if rand or j == 0 or j == nb or k == 0 or k == nc then
					local c = -C + 2 * C * k / nc
					if not keil or b * C - c * B <= 1e-6 then gib(a, b, c) end
				end
			end
		end
		if keil then
			local ns = max(nb, nc)
			for j = 0, ns do gib(a, -B + 2 * B * j / ns, -C + 2 * C * j / ns) end
		end
	end
	return l
end

-- Nachschlagen nach Ort: Felder von 4 × 4 Studs
type Netz = { [number]: { Form } }
local X0, X1, Z0, Z1 = 0, 0, 0, 0 -- Felder, in denen gespielt wird (Berge hinter der Mauer reichten sonst über Zehntausende)
local function eintragen(netz: Netz, f: Form, rand: number)
	for ix = max(X0, floor((f.x - f.ex - rand) / ZELLE)), min(X1, floor((f.x + f.ex + rand) / ZELLE)) do
		for iz = max(Z0, floor((f.z - f.ez - rand) / ZELLE)), min(Z1, floor((f.z + f.ez + rand) / ZELLE)) do
			local k = ix * 8192 + iz
			local l = netz[k]
			if l then table.insert(l, f) else netz[k] = { f } end
		end
	end
end
local stempel = 0
-- alle Formen, deren Umriss dem von f auf „rand“ nahekommt
local function nachbarn(netz: Netz, f: Form, rand: number): { Form }
	stempel += 1
	local s = stempel
	local l: { Form } = {}
	for ix = max(X0, floor((f.x - f.ex) / ZELLE)), min(X1, floor((f.x + f.ex) / ZELLE)) do
		for iz = max(Z0, floor((f.z - f.ez) / ZELLE)), min(Z1, floor((f.z + f.ez) / ZELLE)) do
			local q = netz[ix * 8192 + iz]
			if q then
				for _, g in q do
					if g.marke ~= s then
						g.marke = s
						if abs(f.x - g.x) <= f.ex + g.ex + rand and abs(f.z - g.z) <= f.ez + g.ez + rand and abs(f.y - g.y) <= f.ey + g.ey + rand then table.insert(l, g) end
					end
				end
			end
		end
	end
	return l
end

-- Liegt f ganz (auf „tol“ genau) in oder an g? Gerechnet an den acht Ecken: Für runde und eckige Körper reicht das.
local function steckt(f: Form, g: Form, tol: number): boolean
	local A, B, C = f.a, f.b, f.c
	for i = -1, 1, 2 do
		for j = -1, 1, 2 do
			for k = -1, 1, 2 do
				local a, b, c = A * i, B * j, C * k
				if tief(g, f.x + a * f.rx + b * f.ux + c * f.bx, f.y + a * f.ry + b * f.uy + c * f.by, f.z + a * f.rz + b * f.uz + c * f.bz) > tol then return false end
			end
		end
	end
	return true
end

-- Halbe Ausdehnung einer Form in einer Richtung
local function halb(g: Form, ax: number, ay: number, az: number): number
	if g.art == KUGEL then return g.a end
	local p = abs(g.rx * ax + g.ry * ay + g.rz * az)
	if g.art == WALZE then return p * g.a + g.b * sqrt(max(0, 1 - p * p)) end
	return p * g.a + abs(g.ux * ax + g.uy * ay + g.uz * az) * g.b + abs(g.bx * ax + g.by * ay + g.bz * az) * g.c
end
-- Kasten oder Walze um mehrere Formen, in den Achsen von r. lo, hi: Grenzen je Achse, von der Mitte von r aus gemessen (Walze: hi[2] = Halbmesser)
type Grenzen = { number }
local function umfang(r: Form, liste: { Form }, walze: boolean): Grenzen
	local g: Grenzen = { 1e9, -1e9, 1e9, -1e9, 1e9, -1e9 }
	for _, f in liste do
		local dx, dy, dz = f.x - r.x, f.y - r.y, f.z - r.z
		local m, h = dx * r.rx + dy * r.ry + dz * r.rz, halb(f, r.rx, r.ry, r.rz)
		g[1], g[2] = min(g[1], m - h), max(g[2], m + h)
		local mu, mb = dx * r.ux + dy * r.uy + dz * r.uz, dx * r.bx + dy * r.by + dz * r.bz
		if walze then
			g[4] = max(g[4], sqrt(mu * mu + mb * mb) + f.b)
		else
			h = halb(f, r.ux, r.uy, r.uz)
			g[3], g[4] = min(g[3], mu - h), max(g[4], mu + h)
			h = halb(f, r.bx, r.by, r.bz)
			g[5], g[6] = min(g[5], mb - h), max(g[6], mb + h)
		end
	end
	return g
end
local function ausGrenzen(r: Form, g: Grenzen, walze: boolean): Form
	local f = table.clone(r)
	f.art, f.marke, f.s = if walze then WALZE else KASTEN, 0, 1
	f.a = (g[2] - g[1]) / 2
	local m, u, b = (g[1] + g[2]) / 2, 0, 0
	if walze then
		f.b, f.c = g[4], g[4]
	else
		f.b, f.c = (g[4] - g[3]) / 2, (g[6] - g[5]) / 2
		u, b = (g[3] + g[4]) / 2, (g[5] + g[6]) / 2
	end
	f.x, f.y, f.z = r.x + m * r.rx + u * r.ux + b * r.bx, r.y + m * r.ry + u * r.uy + b * r.by, r.z + m * r.rz + u * r.uz + b * r.bz
	umriss(f)
	return f
end

-- quellen: die Teile, um die sich die Hülle legt; deckt: Nummern aller offenen Teile, die sie mit abdeckt
type Huelle = { form: Form, quellen: { Form }, deckt: { number }, weg: boolean, nie: { [Form]: boolean }? }

HU.stand = { huellen = 0, nachtrag = 0, teile = 0, zeichen = 0 }
function HU.uhr(_name: string) end
HU.letzte = {} :: { any }
HU.zahl = { versuche = 0, kern = 0, runden = 0, punkte = 0, gut = 0, kacheln = 0, genau = 0, klein = 0, ecken = 0 }

-- Feld, für das gebaut wird: Mitte und Größe. Was draußen liegt, bleibt durchlässig.
export type Feld = {
	x: number, z: number, w: number, h: number,
	name: string?, -- unter diesem Namen das Ergebnis merken: Steht dieselbe Karte später wieder da, ist sofort alles fertig
	erreichbar: ((x: number, y: number, z: number) -> boolean)?, -- für Räume, die kein Rechteck sind (Lobby)
	fort: ((t: BasePart) -> boolean)?, -- verschwindet beim Anstreichen (shared/Kartenbild.luau): Ragt es nicht selbst vor, lehnt sich keine Hülle daran an
}

-- Gemerktes: Körper ohne Verweis auf Teile, dazu die Nummern der Teile (in der Reihenfolge des Einsammelns), die ein Kennzeichen bekamen
type Gemerkt = { summe: number, koerper: { { form: Form, farbe: Color3, stoff: Enum.Material } }, zeichen: { number }, stand: any }
local gemerkt: { [string]: Gemerkt } = {}
function HU.vergessen() table.clear(gemerkt) end

local function koerperBauen(ziel: Instance, f: Form, farbe: Color3, stoff: Enum.Material)
	local p = Instance.new("Part")
	p.Name = HU.NAME
	p.Anchored = true
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	if f.art == WALZE then p.Shape = Enum.PartType.Cylinder elseif f.art == KUGEL then p.Shape = Enum.PartType.Ball elseif f.art == KEIL then p.Shape = Enum.PartType.Wedge end
	p.Size = Vector3.new(f.a * 2, f.b * 2, f.c * 2)
	p.CFrame = CFrame.new(f.x, f.y, f.z, f.rx, f.ux, f.bx, f.ry, f.uy, f.by, f.rz, f.uz, f.bz)
	p.Color = farbe
	p.Material = stoff
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = ziel
end

-- Hüllen für alles unter „wurzel“ bauen (Eltern: ziel). Gibt die Körper zurück, für das Wegenetz.
function HU.bauen(ziel: Instance, wurzel: Instance, feldmass: Feld): { Form }
	local FX, FZ, FW, FH = feldmass.x, feldmass.z, feldmass.w / 2, feldmass.h / 2
	X0, X1, Z0, Z1 = floor((FX - FW) / ZELLE) - 1, floor((FX + FW) / ZELLE) + 1, floor((FZ - FH) / ZELLE) - 1, floor((FZ + FH) / ZELLE) + 1
	local fest: Netz, sicht: Netz = {}, {}
	local zier: { Form } = {}
	local ausnahmen, grenze = HU.AUSNAHMEN, HU.GRENZE
	local erreichbar = feldmass.erreichbar

	-- 1. Einsammeln: alle Teile der Reihe nach. Was sich beim Spieler bewegt, bleibt außen vor.
	local teile: { BasePart } = {}
	local function sammeln(liste: { Instance })
		for _, t in liste do
			if t:IsA("BasePart") then
				table.insert(teile, t)
				sammeln(t:GetChildren())
			elseif t:IsA("Model") or t:IsA("Folder") then
				if not t:GetAttribute("Leben") and t.Name ~= "Fern" and t.Name ~= "Leben" then sammeln(t:GetChildren()) end
			end
		end
	end
	sammeln(wurzel:GetChildren())
	-- Dieselbe Karte wie schon einmal? Dann steht das Ergebnis fest (Prüfsumme über Ort und Größe jedes Teils)
	local summe = 0
	if feldmass.name then
		for _, t in teile do
			local p, g = t.Position, t.Size
			summe = (summe * 1.1 + p.X * 3.1 + p.Y * 7.7 + p.Z * 5.3 + g.X * 11.9 + g.Y * 13.7 + g.Z * 17.3 + (if t.CanCollide ~= false then 29.3 else 0)) % 1000003
		end
		local alt = gemerkt[feldmass.name]
		if alt and alt.summe == summe then
			local formen: { Form } = {}
			for i, k in alt.koerper do
				koerperBauen(ziel, k.form, k.farbe, k.stoff)
				formen[i] = k.form
			end
			for _, i in alt.zeichen do teile[i]:SetAttribute(HU.ZEICHEN, true) end
			HU.stand = alt.stand
			return formen
		end
	end
	local nummer: { [BasePart]: number } = {}
	local fort, geht = feldmass.fort, {} :: { Form }
	for i, t in teile do
		Takt.punkt()
		nummer[t] = i
		local name = t.Name
		if name ~= "Boden" and not (LICHT[name] and name ~= "Sperre") then
			local g = t.Size
			local dick, lang = min(g.X, g.Y, g.Z), max(g.X, g.Y, g.Z)
			local liste = formen(t)
			local breiter = if #liste > 1 then formen(t, MEHR) else liste
			local hoch = 0 -- Oberkante des ganzen Dings (seine einzelnen Schichten können niedriger sein)
			for _, f in liste do hoch = max(hoch, f.y + f.ey) end
			for i, f in liste do
				if abs(f.x - FX) - f.ex < FW + 1 and abs(f.z - FZ) - f.ez < FH + 1 and f.y + f.ey > 0 then
					local sichtbar = t.Transparency < 0.6
					if t.CanCollide ~= false or t.CanQuery ~= false then
						eintragen(fest, f, GESUCHT)
						eintragen(sicht, f, HU.UEBERSTAND)
					elseif sichtbar then
						if fort and fort(t) then table.insert(geht, f) else eintragen(sicht, f, HU.UEBERSTAND) end
						if hoch > grenze and lang >= 0.6 and not ausnahmen[name] and t.Material ~= Enum.Material.ForceField and not (dick < 0.25 and f.y - f.ey >= 7.5) then
							table.insert(zier, breiter[i])
						end
					end
				end
			end
		end
	end

	HU.uhr("sammeln")
	-- 2. Was steht vor? (mehr als GESUCHT vor jeder Wand und über dem Boden)
	local offen: { Form } = {}
	local stellen: { { number } } = {}
	for _, f in zier do
		Takt.punkt()
		local nah = nachbarn(fest, f, GESUCHT)
		local drin = false
		for _, g in nah do
			if steckt(f, g, GESUCHT) then
				drin = true
				break
			end
		end
		if not drin then
			local p = punkte(f, SCHRITT, 14)
			local frei: { number } = {}
			local n = 0
			for i = 1, #p, 3 do
				local x, y, z = p[i], p[i + 1], p[i + 2]
				if y > GESUCHT and abs(x - FX) <= FW and abs(z - FZ) <= FH and (not erreichbar or erreichbar(x, y, z)) then
					local da = false
					for _, g in nah do
						if abs(x - g.x) - g.ex < 1.05 and abs(y - g.y) - g.ey < 1.05 and abs(z - g.z) - g.ez < 1.05 and tief(g, x, y, z) <= GESUCHT then
							da = true
							break
						end
					end
					if not da then
						frei[n + 1], frei[n + 2], frei[n + 3] = x, y, z
						n += 3
					end
				end
			end
			if n > 0 then
				table.insert(offen, f)
				table.insert(stellen, frei)
			end
		end
	end

	if #geht > 0 then
		local ragt: { [BasePart]: boolean } = {}
		for _, f in offen do ragt[f.teil :: BasePart] = true end
		for _, f in geht do
			if ragt[f.teil :: BasePart] then eintragen(sicht, f, HU.UEBERSTAND) end
		end
	end
	HU.uhr("offen")
	-- 3. Formen wählen, die großen zuerst: Ein Teil bekommt seine eigene Form als Hülle, wenn die schon gewählten es nicht ganz decken
	local ordnung: { number } = {}
	for i in offen do ordnung[i] = i end
	local groesse: { number } = {}
	for i, f in offen do groesse[i] = f.a * f.b + f.b * f.c + f.a * f.c end
	table.sort(ordnung, function(i, j) return if groesse[i] ~= groesse[j] then groesse[i] > groesse[j] else i < j end)
	local gewaehlt: Netz = {}
	local huellen: { Huelle } = {}
	local zu: { [Form]: Huelle } = {}
	for _, i in ordnung do
		Takt.punkt()
		local f, l = offen[i], stellen[i]
		local nah = nachbarn(gewaehlt, f, GEDECKT)
		local treffer: { [Form]: number } = {}
		local gedeckt = #nah > 0
		if gedeckt then
			for k = 1, #l, 3 do
				local da = false
				for _, g in nah do
					if tief(g, l[k], l[k + 1], l[k + 2]) <= GEDECKT then
						da = true
						treffer[g] = (treffer[g] or 0) + 1
						break
					end
				end
				if not da then
					gedeckt = false
					break
				end
			end
		end
		if gedeckt then
			local beste: Form? = nil
			for _, g in nah do
				if treffer[g] and (not beste or treffer[g] > treffer[beste :: Form]) then beste = g end
			end
			table.insert(zu[beste :: Form].deckt, i)
		else
			local h: Huelle = { form = f, quellen = { f }, deckt = { i }, weg = false }
			table.insert(huellen, h)
			zu[f] = h
			eintragen(gewaehlt, f, 0.5)
		end
	end
	HU.uhr("waehlen")

	-- 4. Zusammenfassen: ein Kasten (oder eine Walze) um mehrere Teile. Er wird so lange kleiner gemacht, bis er nirgends mehr zu weit vorsteht;
	-- was dann noch herausschaut, darf es höchstens GEDECKT weit tun.
	-- Abstand zum nächsten sichtbaren Teil (nil: der Boden ist am nächsten). Was höchstens „genug“ weit weg liegt, reicht, dann wird nicht weitergesucht
	local function abstand(nah: { Form }, x: number, y: number, z: number, genug: number): (number, Form?)
		if y <= genug then return max(0, y), nil end
		local best, wer = y, nil :: Form?
		for i, g in nah do
			-- erst der grobe Umriss: Was so schon weiter weg ist als das Nächste, braucht keine genaue Rechnung
			if abs(y - g.y) - g.ey < best and abs(x - g.x) - g.ex < best and abs(z - g.z) - g.ez < best then
				local d = weit(g, x, y, z)
				if d < best then
					best, wer = d, g
					if d <= genug then
						-- der letzte Treffer kommt nach vorn: Der nächste Punkt liegt meist am selben Teil
						if i > 1 then nah[i], nah[1] = nah[1], g end
						return d, g
					end
				end
			end
		end
		return best, wer
	end
	-- Steht der Kasten (die Walze) k irgendwo mehr als UEBERSTAND vor? Nicht an Punkten gemessen, sondern an ganzen Kacheln: Ist die Mitte einer
	-- Kachel so nah am Sichtbaren, dass auch ihre Ecken es noch sind, ist sie gut; ebenso, wenn alle vier Ecken nah genug an ein und demselben Teil
	-- liegen (jedes Teil ist gewölbt, nie hohl). Sonst wird sie geviertelt. So gilt die Grenze überall und nicht nur dort, wo ein Messpunkt lag.
	local GANZ = HU.UEBERSTAND - 0.001
	local function stehtVor(k: Form, nah: { Form }, melden: (number, number, number, number) -> ()): boolean
		local A, B, C, vor = k.a, k.b, k.c, false
		-- Mitte der Kachel und ihre beiden halben Kanten
		local function kachel(x: number, y: number, z: number, ux: number, uy: number, uz: number, vx: number, vy: number, vz: number)
			local lu, lv = ux * ux + uy * uy + uz * uz, vx * vx + vy * vy + vz * vz
			local halbe = sqrt(lu + lv)
			HU.zahl.kacheln += 1
			local d, g = abstand(nah, x, y, z, max(0.03, GANZ - halbe))
			if d + halbe <= GANZ then return end
			if halbe <= 0.02 or (d > GANZ and halbe <= 0.3) then
				vor = true
				melden(x, y, z, (d - ERLAUBT) * sqrt(lu * lv))
				return
			end
			if d <= GANZ then
				if g then
					if halbe < g.ex + g.ey + g.ez + GANZ and weit(g, x + ux + vx, y + uy + vy, z + uz + vz) <= GANZ and weit(g, x - ux - vx, y - uy - vy, z - uz - vz) <= GANZ
						and weit(g, x + ux - vx, y + uy - vy, z + uz - vz) <= GANZ and weit(g, x - ux + vx, y - uy + vy, z - uz + vz) <= GANZ then
						return
					end
				elseif y + abs(uy) + abs(vy) <= GANZ then
					return
				end
			end
			if lu > lv * 4 then
				ux, uy, uz = ux / 2, uy / 2, uz / 2
				kachel(x - ux, y - uy, z - uz, ux, uy, uz, vx, vy, vz)
				kachel(x + ux, y + uy, z + uz, ux, uy, uz, vx, vy, vz)
			elseif lv > lu * 4 then
				vx, vy, vz = vx / 2, vy / 2, vz / 2
				kachel(x - vx, y - vy, z - vz, ux, uy, uz, vx, vy, vz)
				kachel(x + vx, y + vy, z + vz, ux, uy, uz, vx, vy, vz)
			else
				ux, uy, uz, vx, vy, vz = ux / 2, uy / 2, uz / 2, vx / 2, vy / 2, vz / 2
				kachel(x - ux - vx, y - uy - vy, z - uz - vz, ux, uy, uz, vx, vy, vz)
				kachel(x + ux - vx, y + uy - vy, z + uz - vz, ux, uy, uz, vx, vy, vz)
				kachel(x - ux + vx, y - uy + vy, z - uz + vz, ux, uy, uz, vx, vy, vz)
				kachel(x + ux + vx, y + uy + vy, z + uz + vz, ux, uy, uz, vx, vy, vz)
			end
		end
		local ax, ay, az, bx, by, bz, cx, cy, cz = k.rx * A, k.ry * A, k.rz * A, k.ux * B, k.uy * B, k.uz * B, k.bx * C, k.by * C, k.bz * C
		local x, y, z = k.x, k.y, k.z
		if k.art == WALZE then
			-- Der Mantel als Vieleck um die Walze herum: Liegt das nah genug, dann erst recht sie selbst. Die Deckel als Quadrate, soweit sie zum Kreis gehören
			local n = max(8, min(24, ceil(PI / math.acos(B / (B + 0.02)))))
			local h = math.tan(PI / n)
			for i = 0, n - 1 do
				local c, s = cos(2 * PI * i / n), sin(2 * PI * i / n)
				kachel(x + bx * c + cx * s, y + by * c + cy * s, z + bz * c + cz * s, ax, ay, az, (cx * c - bx * s) * h, (cy * c - by * s) * h, (cz * c - bz * s) * h)
			end
			local m = max(1, ceil(2 * B / 0.3))
			for i = 0, m - 1 do
				for j = 0, m - 1 do
					local p, q = (2 * i + 1) / m - 1, (2 * j + 1) / m - 1
					if max(0, abs(p) - 1 / m) ^ 2 + max(0, abs(q) - 1 / m) ^ 2 < 1 then
						local ox, oy, oz = bx * p + cx * q, by * p + cy * q, bz * p + cz * q
						kachel(x + ax + ox, y + ay + oy, z + az + oz, bx / m, by / m, bz / m, cx / m, cy / m, cz / m)
						kachel(x - ax + ox, y - ay + oy, z - az + oz, bx / m, by / m, bz / m, cx / m, cy / m, cz / m)
					end
				end
			end
		else
			for i = -1, 1, 2 do
				kachel(x + ax * i, y + ay * i, z + az * i, bx, by, bz, cx, cy, cz)
				kachel(x + bx * i, y + by * i, z + bz * i, ax, ay, az, cx, cy, cz)
				kachel(x + cx * i, y + cy * i, z + cz * i, ax, ay, az, bx, by, bz)
			end
		end
		return vor
	end
	local GEH = 0.18 -- so viel wird eine Seite je Schritt zurückgenommen
	local function passend(r: Form, quellen: { Form }, deckt: { number }, walze: boolean): Form?
		local g = umfang(r, quellen, walze)
		local start = table.clone(g)
		local k = ausGrenzen(r, g, walze)
		local nah = nachbarn(sicht, k, HU.UEBERSTAND)
		HU.zahl.versuche += 1
		table.sort(nah, function(p: Form, q: Form) return p.ex * p.ey * p.ez > q.ex * q.ey * q.ez end) -- die großen zuerst: Dort endet die Suche meist schon
		-- Schnelltest: Auch der kleinste erlaubte Kasten (jede Seite um GEDECKT zurückgenommen) muss überall nah am Sichtbaren liegen
		do
			local function kern(lo: number, hi: number): (number, number)
				if hi - lo > 2 * GEDECKT then return lo + GEDECKT, hi - GEDECKT end
				return (lo + hi) / 2, (lo + hi) / 2
			end
			local a0, a1 = kern(g[1], g[2])
			local b0, b1, c0, c1 = 0, 0, 0, 0
			if walze then
				b1 = max(0, g[4] - GEDECKT)
				b0 = -b1
			else
				b0, b1 = kern(g[3], g[4])
				c0, c1 = kern(g[5], g[6])
			end
			local da, db, dc = max(1, ceil((a1 - a0) / 0.6)), max(1, ceil((b1 - b0) / 0.6)), max(1, ceil((c1 - c0) / 0.6))
			for i = 0, da do
				for j = 0, db do
					for l = 0, dc do
						if i == 0 or i == da or j == 0 or j == db or l == 0 or l == dc then
							local a, b, c = a0 + (a1 - a0) * i / da, b0 + (b1 - b0) * j / db, c0 + (c1 - c0) * l / dc
							if abstand(nah, r.x + a * r.rx + b * r.ux + c * r.bx, r.y + a * r.ry + b * r.uy + c * r.by, r.z + a * r.rz + b * r.uz + c * r.bz, ERLAUBT) > ERLAUBT then
								HU.zahl.kern += 1
								return nil
							end
						end
					end
				end
			end
		end
		-- Wie viel zu weit vorstehende Fläche liegt an jeder der sechs Seiten?
		local last = { 0, 0, 0, 0, 0, 0 }
		local function melden(x: number, y: number, z: number, d: number)
			local dx, dy, dz = x - r.x, y - r.y, z - r.z
			local qa = dx * r.rx + dy * r.ry + dz * r.rz
			local qb, qc = dx * r.ux + dy * r.uy + dz * r.uz, dx * r.bx + dy * r.by + dz * r.bz
			if qa - g[1] < GEH then last[1] += d end
			if g[2] - qa < GEH then last[2] += d end
			if walze then
				if g[4] - sqrt(qb * qb + qc * qc) < GEH then last[4] += d end
			else
				if qb - g[3] < GEH then last[3] += d end
				if g[4] - qb < GEH then last[4] += d end
				if qc - g[5] < GEH then last[5] += d end
				if g[6] - qc < GEH then last[6] += d end
			end
		end
		-- erst grob an Punkten, am Ende genau
		local genau, punktschritt = false, max(0.4, max(k.a, k.b, k.c) / 6)
		for _ = 1, 28 do
			local schlecht = false
			table.clear(last)
			for i = 1, 6 do last[i] = 0 end
			HU.zahl.runden += 1
			if genau then
				schlecht = stehtVor(k, nah, melden)
				HU.zahl.genau += 1
			else
				local p = punkte(k, punktschritt, 12)
				HU.zahl.punkte += #p / 3
				for i = 1, #p, 3 do
					local x, y, z = p[i], p[i + 1], p[i + 2]
					local d = abstand(nah, x, y, z, ERLAUBT)
					if d > ERLAUBT then
						schlecht = true
						melden(x, y, z, d - ERLAUBT)
					end
				end
				if not schlecht then
					genau = true
					continue
				end
			end
			if not schlecht then
				-- Deckt der Kasten noch alles, was er soll?
				local rund = nachbarn(gewaehlt, k, 0.6)
				for _, i in deckt do
					local l = stellen[i]
					for j = 1, #l, 3 do
						if tief(k, l[j], l[j + 1], l[j + 2]) > GEDECKT then
							local da = false
							for _, h in rund do
								if not zu[h].weg and zu[h].form == h and not table.find(quellen, h) and tief(h, l[j], l[j + 1], l[j + 2]) <= GEDECKT then
									da = true
									break
								end
							end
							if not da then return nil end
						end
					end
				end
				HU.zahl.gut += 1
				return k
			end
			local seite, wert = 0, 0
			for i = 1, 6 do
				if last[i] > wert and abs(g[i] - start[i]) + GEH <= GEDECKT then seite, wert = i, last[i] end
			end
			if seite == 0 then return nil end
			-- alle Seiten, an denen es fast ebenso schlimm ist, gleich mit
			for i = 1, 6 do
				if last[i] > wert * 0.6 and abs(g[i] - start[i]) + GEH <= GEDECKT then g[i] += if i % 2 == 1 then GEH else -GEH end
			end
			if g[2] - g[1] < 0.1 or (not walze and (g[4] - g[3] < 0.1 or g[6] - g[5] < 0.1)) or (walze and g[4] < 0.05) then return nil end
			k = ausGrenzen(r, g, walze)
		end
		return nil
	end
	local function gerade(f: Form): boolean
		return max(abs(f.rx), abs(f.ry), abs(f.rz)) > 0.9999 and max(abs(f.ux), abs(f.uy), abs(f.uz)) > 0.9999
	end
	local function achsgleich(p: Form, q: Form): boolean
		if p.art ~= WALZE or q.art ~= WALZE or abs(p.rx * q.rx + p.ry * q.ry + p.rz * q.rz) < 0.9999 then return false end
		local dx, dy, dz = q.x - p.x, q.y - p.y, q.z - p.z
		local l = dx * p.rx + dy * p.ry + dz * p.rz
		return dx * dx + dy * dy + dz * dz - l * l < 0.01
	end
	local WELT: Form = { art = KASTEN, x = 0, y = 0, z = 0, rx = 1, ry = 0, rz = 0, ux = 0, uy = 1, uz = 0, bx = 0, by = 0, bz = 1, a = 1, b = 1, c = 1, ex = 1, ey = 1, ez = 1, s = 1, marke = 0, teil = nil }
	local dran = 1
	while dran <= #huellen do
		local h = huellen[dran]
		dran += 1
		if not h.weg then
			local p = h.form
			for _, q in nachbarn(gewaehlt, p, 0.4) do
				local g = zu[q]
				if q ~= p and not g.weg and not (h.nie and h.nie[q]) then
					Takt.punkt()
					local quellen, deckt = table.clone(h.quellen), table.clone(h.deckt)
					for _, f in g.quellen do table.insert(quellen, f) end
					for _, f in g.deckt do table.insert(deckt, f) end
					local k: Form? = nil
					local gleich = true
					for _, f in quellen do gleich = gleich and achsgleich(quellen[1], f) end
					if gleich then k = passend(quellen[1], quellen, deckt, true) end
					if not k then k = passend(WELT, quellen, deckt, false) end
					if not k and p.art ~= KUGEL and not gerade(p) then k = passend(p, quellen, deckt, false) end
					if not k and q.art ~= KUGEL and not gerade(q) then k = passend(q, quellen, deckt, false) end
					if k then
						h.weg, g.weg = true, true
						local n: Huelle = { form = k, quellen = quellen, deckt = deckt, weg = false }
						table.insert(huellen, n) -- kommt am Ende noch einmal dran: Der größere Körper passt vielleicht mit einem weiteren zusammen
						zu[k] = n
						eintragen(gewaehlt, k, 0.5)
						break
					else
						g.nie = g.nie or {};
						(g.nie :: any)[p] = true
					end
				end
			end
		end
	end
	HU.uhr("fassen")

	-- 5. Nachsehen: Jede offene Stelle muss gedeckt sein. Wo das Zusammenfassen etwas freigelegt hat, bekommt das Teil doch seine eigene Hülle.
	local nachtrag = 0
	for _, i in ordnung do
		Takt.punkt()
		local f, l = offen[i], stellen[i]
		local nah = nachbarn(gewaehlt, f, GEDECKT)
		for k = 1, #l, 3 do
			local da = false
			for _, g in nah do
				if not zu[g].weg and tief(g, l[k], l[k + 1], l[k + 2]) <= GEDECKT + 0.01 then
					da = true
					break
				end
			end
			if not da then
				local n = table.clone(f)
				n.marke = 0
				local h: Huelle = { form = n, quellen = { f }, deckt = { i }, weg = false }
				table.insert(huellen, h)
				zu[n] = h
				eintragen(gewaehlt, n, 0.5)
				nachtrag += 1
				break
			end
		end
	end
	HU.uhr("nachsehen")

	-- 6. Bauen
	local alle: { Form } = {}
	local zeichen = 0
	local merk: Gemerkt = { summe = summe, koerper = {}, zeichen = {}, stand = nil }
	for _, h in huellen do
		Takt.punkt()
		if not h.weg then
			local groesstes = h.quellen[1]
			for _, q in h.quellen do
				if q.a * q.b * q.c > groesstes.a * groesstes.b * groesstes.c then groesstes = q end
			end
			local vorbild = groesstes.teil :: BasePart
			local f = h.form
			koerperBauen(ziel, f, vorbild.Color, vorbild.Material)
			local ohne = table.clone(f)
			ohne.teil = nil -- sonst bliebe die alte Karte im Speicher (die Liste hängt am Plan der Karte, und den gibt es für immer)
			table.insert(alle, ohne)
			table.insert(merk.koerper, { form = ohne, farbe = vorbild.Color, stoff = vorbild.Material })
			-- Kennzeichen: Wo sähe man auf „Niedrig“ nichts mehr? Das Teil, das die meisten solcher Stellen belegt, bleibt; dann das nächste
			local gross = table.clone(f)
			gross.ex, gross.ey, gross.ez = f.ex + 0.4, f.ey + 0.4, f.ez + 0.4
			local punktliste = punkte(f, 0.6, 8)
			local nah = nachbarn(sicht, gross, 0.2)
			local leer: { number } = {}
			for i = 1, #punktliste, 3 do
				local x, y, z = punktliste[i], punktliste[i + 1], punktliste[i + 2]
				if y > NAH then
					local da = false
					for _, g in nah do
						if g.steht == nil then g.steht = bleibt(g.teil :: BasePart) end
						if g.steht and weit(g, x, y, z) <= NAH then
							da = true
							break
						end
					end
					if not da then table.insert(leer, i) end
				end
			end
			while #leer > 0 do
				local bestes: Form?, menge = nil, 0
				for _, g in nah do
					if not g.steht then
						local n = 0
						for _, i in leer do
							if weit(g, punktliste[i], punktliste[i + 1], punktliste[i + 2]) <= NAH then n += 1 end
						end
						if n > menge or (n == menge and n > 0 and bestes and g.a * g.b * g.c > bestes.a * bestes.b * bestes.c) then bestes, menge = g, n end
					end
				end
				if not bestes then break end
				local t = bestes.teil :: BasePart
				bestes.steht = true
				t:SetAttribute(HU.ZEICHEN, true)
				table.insert(merk.zeichen, nummer[t])
				zeichen += 1
				local uebrig: { number } = {}
				for _, i in leer do
					if weit(bestes, punktliste[i], punktliste[i + 1], punktliste[i + 2]) > NAH then table.insert(uebrig, i) end
				end
				leer = uebrig
			end
		end
	end
	HU.stand = { huellen = #alle, nachtrag = nachtrag, teile = #offen, zeichen = zeichen }
	merk.stand = HU.stand
	if feldmass.name then gemerkt[feldmass.name] = merk end
	HU.letzte = {}
	for _, h in huellen do if not h.weg then table.insert(HU.letzte, h) end end
	HU.uhr("bauen")
	return alle
end

-- Was Läufer sperrt, als Rechtecke { x0, x1, z0, z1, Nummer der Hülle } (Kartenmitte = 0/0): alles, was zwischen STUFE und LAUF_OBEN liegt.
-- Schräges und Gedrehtes wird entlang seiner längsten Seite in Scheiben geteilt, sonst sperrte eine lehnende Stange ein ganzes Quadrat.
function HU.grundriss(liste: { Form }): { { number } }
	local r: { { number } } = {}
	for nr, f in liste do
		if f.y - f.ey < HU.LAUF_OBEN and f.y + f.ey > HU.STUFE then
			if f.art == KUGEL then
				-- Kugeln, die halb im Boden stecken: so breit, wie sie über Fußhöhe noch sind
				local d = max(0, HU.STUFE - f.y, f.y - HU.LAUF_OBEN)
				local b = sqrt(max(0, f.a * f.a - d * d))
				if b > 0.05 then table.insert(r, { f.x - b, f.x + b, f.z - b, f.z + b, nr }) end
			else
				local lx, ly, lz, l, q1, q2 = f.rx, f.ry, f.rz, f.a, f.b, f.c
				if f.art ~= WALZE then
					if f.b > l and f.b >= f.c then lx, ly, lz, l, q1, q2 = f.ux, f.uy, f.uz, f.b, f.a, f.c elseif f.c > l then lx, ly, lz, l, q1, q2 = f.bx, f.by, f.bz, f.c, f.a, f.b end
				end
				-- steht die lange Seite senkrecht oder liegt sie gerade, reicht ein Rechteck
				local schief = max(abs(lx), abs(ly), abs(lz)) < 0.999
				local n = if schief then max(1, min(8, ceil(l / max(q1, q2, 0.4)))) else 1
				local dx, dy, dz = f.ex - abs(lx) * l * (1 - 1 / n), f.ey - abs(ly) * l * (1 - 1 / n), f.ez - abs(lz) * l * (1 - 1 / n)
				for i = 1, n do
					local t = l * ((2 * i - 1) / n - 1)
					local x, y, z = f.x + lx * t, f.y + ly * t, f.z + lz * t
					if y - dy < HU.LAUF_OBEN and y + dy > HU.STUFE then table.insert(r, { x - dx, x + dx, z - dz, z + dz, nr }) end
				end
			end
		end
	end
	return r
end

-- ---------- Gassen ----------
-- Seit Zierde fest ist, darf ein Ding an der Wand keinen Durchgang mehr zustellen: Wo vorher 3,4 Studs Platz waren, müssen sie bleiben –
-- davor, schräg zur nächsten Ecke und auch vor den Dingen daneben. Wer etwas hinstellt (Weltding.boden, Detail, Fassade), fragt hier.
HU.GASSE = 3.4
type Ding = { number } -- x0, x1, z0, z1, Richtung von der Wand weg (x, z)
local mauern: { { number } }, dinge: { Ding } = {}, {}
local feldX, feldZ = 0, 0

function HU.gassen(m: any)
	mauern, dinge = {}, {}
	feldX, feldZ = m.w / 2, m.h / 2
	for _, p in m.parts do
		if p[5] < HU.LAUF_OBEN and p[6] > HU.LAUF_UNTEN then table.insert(mauern, { p[1] - feldX, p[1] + p[3] - feldX, p[2] - feldZ, p[2] + p[4] - feldZ }) end
	end
end

local function luft(x: number, z: number, auchDinge: boolean): boolean
	local r = HU.GASSE / 2
	if abs(x) > feldX - r or abs(z) > feldZ - r then return false end
	r = (r - 0.01) * (r - 0.01)
	for _, g in mauern do
		local dx, dz = max(0, g[1] - x, x - g[2]), max(0, g[3] - z, z - g[4])
		if dx * dx + dz * dz < r then return false end
	end
	if auchDinge then
		for _, g in dinge do
			local dx, dz = max(0, g[1] - x, x - g[2]), max(0, g[3] - z, z - g[4])
			if dx * dx + dz * dz < r then return false end
		end
	end
	return true
end

-- Kommt man an diesem Ding noch vorbei, wo man es vorher konnte?
local function vorbei(d: Ding): boolean
	local nx, nz, r = d[5], d[6], HU.GASSE / 2
	local tief = if nx ~= 0 then d[2] - d[1] else d[4] - d[3]
	local breit = if nx ~= 0 then d[4] - d[3] else d[2] - d[1]
	local mx, mz = (d[1] + d[2]) / 2 - nx * tief / 2, (d[3] + d[4]) / 2 - nz * tief / 2 -- Mitte am Wandfuß
	for i = -2, 2 do
		local x, z = mx - nz * breit * i / 4, mz + nx * breit * i / 4
		local vorher, jetzt = false, false
		for t = r, r + tief, 0.2 do vorher = vorher or luft(x + nx * t, z + nz * t, false) end
		if vorher then
			for t = r + tief, r + tief + 2, 0.2 do
				jetzt = luft(x + nx * t, z + nz * t, true)
				if jetzt then break end
			end
			if not jetzt then return false end
		end
	end
	-- schräg und seitlich: die kürzeste Linie zu jedem Nachbarn
	local function linie(px: number, pz: number, qx: number, qz: number): boolean
		local dx, dz = px - qx, pz - qz
		local l = sqrt(dx * dx + dz * dz)
		if l < 0.02 then return true end
		for t = 0, l + r + 1, 0.2 do
			if luft(qx + dx / l * t, qz + dz / l * t, false) then return false end
		end
		return true
	end
	local function pruefen(g: { number }): boolean
		local dx, dz = max(g[1] - d[2], d[1] - g[2]), max(g[3] - d[4], d[3] - g[4])
		if g == d or dx >= HU.GASSE or dz >= HU.GASSE or (dx <= 0.02 and dz <= 0.02) or max(dx, 0) ^ 2 + max(dz, 0) ^ 2 >= HU.GASSE ^ 2 then return true end
		if (if nx > 0 then g[2] <= d[1] + 0.1 elseif nx < 0 then g[1] >= d[2] - 0.1 elseif nz > 0 then g[4] <= d[3] + 0.1 else g[3] >= d[4] - 0.1) then return true end -- die Wand dahinter
		local sx, sz = if g[1] >= d[2] then 1 else -1, if g[3] >= d[4] then 1 else -1
		if dx > 0.01 and dz > 0.01 then return linie(if sx > 0 then d[2] else d[1], if sz > 0 then d[4] else d[3], if sx > 0 then g[1] else g[2], if sz > 0 then g[3] else g[4]) end
		for q = 0, 4 do
			if dx > 0.01 then
				local z = max(d[3], g[3]) + (min(d[4], g[4]) - max(d[3], g[3])) * q / 4
				if not linie(if sx > 0 then d[2] else d[1], z, if sx > 0 then g[1] else g[2], z) then return false end
			else
				local x = max(d[1], g[1]) + (min(d[2], g[2]) - max(d[1], g[1])) * q / 4
				if not linie(x, if sz > 0 then d[4] else d[3], x, if sz > 0 then g[3] else g[4]) then return false end
			end
		end
		return true
	end
	for _, g in mauern do if not pruefen(g) then return false end end
	for _, g in dinge do if not pruefen(g) then return false end end
	return true
end

-- b: am Fuß der Wand, +Z zeigt ins Feld. Darf hier ein Ding dieser Breite und Tiefe stehen? Mit „merken“ steht es danach da.
function HU.gasse(b: CFrame, breit: number, tief: number, merken: boolean?): boolean
	local v, p = b.LookVector, b.Position
	local nx, nz = floor(-v.X + 0.5), floor(-v.Z + 0.5)
	local hx, hz = abs(nz) * breit / 2, abs(nx) * breit / 2
	local d: Ding = { min(p.X - hx, p.X + nx * tief), max(p.X + hx, p.X + nx * tief), min(p.Z - hz, p.Z + nz * tief), max(p.Z + hz, p.Z + nz * tief), nx, nz }
	table.insert(dinge, d)
	local ok = vorbei(d)
	if ok then
		for _, g in dinge do
			if g ~= d and max(g[1] - d[2], d[1] - g[2]) < 6 and max(g[3] - d[4], d[3] - g[4]) < 6 and not vorbei(g) then
				ok = false
				break
			end
		end
	end
	if not (ok and merken) then table.remove(dinge) end
	return ok
end

return HU
