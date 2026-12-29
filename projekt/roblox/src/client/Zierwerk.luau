--!strict
-- Zierwerk (23.12.): der letzte Schliff an der Karte, den jeder Rechner selbst baut – Schatten am Boden (Bodenlicht.luau), das große Zeichen in der
-- Mitte (Mittelbild.luau), Sprossen, Vorhänge und
-- Fensterbänke an den gemalten Fenstern, die gesprühten Wandbilder (Graffiti.luau) und die bewegten Leuchttafeln der Neonstadt (Leuchttafel.luau).
-- Der Server weiß davon nichts und muss nichts davon verschicken (nur wo ein Wandbild hinpasst, sagt er: Spruehwand.luau). Alles ist flach (höchstens 0,4 Studs vor der Wand), niemand stößt daran und kein Schuss trifft es.
-- „Mittel“ bekommt weniger, „Niedrig“ nichts.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Leistung = require(script.Parent.Leistung)
local Kartenbild = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Kartenbild"))
local Bodenlicht = require(script.Parent.Bodenlicht)
local Graffiti = require(script.Parent.Graffiti)
local Leuchttafel = require(script.Parent.Leuchttafel)
local Mittelbild = require(script.Parent.Mittelbild)
local Wappen = require(script.Parent.Wappen)

local Z = {}
Z.FENSTERTEILE = { 0, 320, 900 } -- Teile an Fenstern je Stufe (Niedrig, Mittel, Hoch)
Z.TAFELN = { 0, 8, 24 } -- so viele Leuchttafeln sind zugleich an: die nächsten, die zur Kamera zeigen
Z.BEWEGT = 9 -- davon bewegen sich höchstens so viele
Z.BANNER = { 0, 3, 6 } -- so viele Kriegsbanner bekommen ihren Wolf: die in der Mitte der Karte zuerst
Z.teile = 0 -- Teile an Fenstern beim letzten Bauen
Z.fertig = false
Z.sekunden = 0 -- so lange hat das Bauen gerechnet

local PI = math.pi
local GLATT, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon
local WALZE = Enum.PartType.Cylinder
local c = Color3.fromRGB
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)

local ordner: Folder? = nil
local karte: Instance? = nil
local stufe = 0
local lauf = 0 -- jede neue Karte zählt hoch; ein Bau, der noch unterwegs ist, hört dann auf
local saat = 1
-- eigener Zufall: gleiche Karte = gleiche Vorhänge
local function zufall(): number
	saat = (saat * 16807) % 2147483647
	return saat / 2147483647
end

local function teil(w: CFrame, sx: number, sy: number, sz: number, x: number, y: number, z: number, f: Color3, m: Enum.Material?, rz: number?, form: Enum.PartType?)
	local p = Instance.new("Part")
	p.Name = "Zierwerk"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = m or GLATT
	p.Color = f
	if form then p.Shape = form end
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = w * CFrame.new(x, y, z) * CFrame.Angles(0, 0, rz or 0)
	p.Parent = ordner
	Z.teile += 1
end

-- ---------- Fenster ----------
-- Aussehen je Welt: rahmen Farbe der Sprossen, v/q senkrechte und waagerechte Sprossen, dick deren Breite, bank Farbe der Fensterbank,
-- stoff Vorhangfarben (nur helle Fenster), lamellen Zahl der Jalousie-Streifen, kasten Blumenkasten, wer Schattenbild eines Roboters im hellen Fenster
type Stil = { rahmen: Color3, v: number, q: number, dick: number, bank: Color3?, stoff: { Color3 }?, lamellen: number?, rollo: Color3?, blumen: { Color3 }?, wer: number?, strich: Color3? }
local STIL: { [string]: Stil } = {
	hall = { rahmen = c(58, 64, 78), v = 1, q = 1, dick = 0.11, bank = c(92, 100, 118), rollo = c(120, 96, 66), wer = 0.3 },
	neon = { rahmen = c(30, 25, 52), v = 0, q = 0, dick = 0.1, bank = c(52, 44, 84), lamellen = 3, strich = c(255, 70, 214) },
	temple = { rahmen = c(104, 76, 46), v = 2, q = 2, dick = 0.09, bank = c(214, 198, 154) },
	moon = { rahmen = c(98, 108, 128), v = 0, q = 1, dick = 0.14, wer = 0.35 },
	ice = { rahmen = c(236, 240, 244), v = 1, q = 1, dick = 0.11, bank = c(240, 247, 252), stoff = { c(176, 48, 44), c(46, 96, 84), c(196, 120, 52) }, wer = 0.3 },
	desert = { rahmen = c(104, 68, 42), v = 2, q = 2, dick = 0.08, bank = c(236, 200, 150) },
	lava = { rahmen = c(44, 36, 38), v = 4, q = 0, dick = 0.13 },
	port = { rahmen = c(238, 236, 228), v = 1, q = 1, dick = 0.1, bank = c(238, 236, 228), stoff = { c(58, 96, 150), c(196, 76, 60), c(226, 196, 120) }, wer = 0.3 },
	sakura = { rahmen = c(92, 58, 44), v = 2, q = 2, dick = 0.09, wer = 0.4 },
	cave = { rahmen = c(94, 68, 52), v = 1, q = 1, dick = 0.12, bank = c(120, 90, 66), stoff = { c(110, 66, 150), c(150, 76, 60) }, wer = 0.3 },
	roof = { rahmen = c(238, 234, 224), v = 1, q = 1, dick = 0.1, bank = c(226, 220, 206), blumen = { c(255, 96, 110), c(255, 206, 80), c(250, 250, 255), c(214, 110, 240) } },
}
STIL.zmb = STIL.hall

-- w: Mitte der Scheibe an ihrer Oberfläche, +Z zeigt nach draußen. knapp = nur Sprossen und Bank
local function fenster(w: CFrame, b: number, h: number, rund: boolean, an: boolean, farbe: Color3, s: Stil, knapp: boolean)
	local dunkel = farbe:Lerp(c(26, 20, 34), 0.78)
	if an and not knapp then
		-- Schattenbild: Ein Roboter steht im hellen Fenster (Rumpf, Kopf, Fühler)
		if h > 1.3 and zufall() < (s.wer or 0) then
			local g, x, u = math.min(h, 1.9), (zufall() - 0.5) * b * 0.3, -h / 2
			if rund then u += h * 0.12 end
			teil(w, g * 0.42, g * 0.28, 0.02, x, u + g * 0.14, 0.03, dunkel)
			teil(w, g * 0.36, g * 0.26, 0.02, x, u + g * 0.43, 0.03, dunkel)
			teil(w, g * 0.05, g * 0.2, 0.02, x + g * 0.08, u + g * 0.64, 0.03, dunkel)
		end
		if s.stoff then
			local f = s.stoff[1 + math.floor(zufall() * #s.stoff) % #s.stoff]
			local breit = b * (0.2 + zufall() * 0.08)
			for _, t in { -1, 1 } do teil(w, breit, h, 0.04, t * (b - breit) / 2, 0, 0.06, f) end
			teil(w, b, h * 0.14, 0.06, 0, h * 0.43, 0.08, f:Lerp(SCHWARZ, 0.25))
		elseif s.rollo then
			local tief = h * (0.2 + zufall() * 0.4)
			teil(w, b, tief, 0.04, 0, (h - tief) / 2, 0.06, s.rollo)
		end
	end
	if s.lamellen then
		-- Jalousie: Streifen über der ganzen Scheibe, mal weiter, mal enger
		local n = if knapp then 2 else s.lamellen
		local d = h / (n * (1.7 + zufall() * 0.7))
		for i = 1, n do -- nach dem Krieg: Die mittlere hängt schief und ist abgebrochen
			local kaputt = i == 2
			teil(w, if kaputt then b * 0.72 else b, d, 0.04, if kaputt then -b * 0.13 else 0, h / 2 - (i - 0.5) * h / n, 0.06, s.rahmen, GLATT, if kaputt then 0.12 else 0)
		end
	end
	if not an and not knapp and not rund then
		-- zwei schräge Glanzstreifen auf dem dunklen Glas
		local glanz, l = farbe:Lerp(WEISS, 0.3), math.min(b, h) * 0.5
		teil(w, 0.09, l, 0.02, -b * 0.24, h * 0.12, 0.03, glanz, GLATT, -0.6)
		teil(w, 0.05, l * 0.7, 0.02, -b * 0.24 + 0.2, h * 0.04, 0.03, glanz, GLATT, -0.6)
	end
	local innen = if rund then 0.94 else 1
	for i = 1, s.v do teil(w, s.dick, h * innen, 0.07, (i / (s.v + 1) - 0.5) * b, 0, 0.11, s.rahmen) end
	for i = 1, s.q do teil(w, b * innen, s.dick, 0.06, 0, (i / (s.q + 1) - 0.5) * h, 0.11, s.rahmen) end
	if s.bank and not rund then
		teil(w, b + 0.6, 0.15, 0.4, 0, -h / 2 - 0.26, 0.14, s.bank)
		if s.strich then teil(w, b + 0.3, 0.07, 0.42, 0, -h / 2 - 0.38, 0.12, if an then farbe else s.strich, NEON) end
		if s.blumen and not knapp and zufall() < 0.45 then
			-- Blumenkasten: Trog, Grün, drei Blüten
			teil(w, b + 0.1, 0.34, 0.36, 0, -h / 2 - 0.02, 0.18, c(126, 80, 54))
			teil(w, b, 0.24, 0.34, 0, -h / 2 + 0.22, 0.18, c(84, 136, 66), Enum.Material.LeafyGrass, 0.05)
			local f = s.blumen[1 + math.floor(zufall() * #s.blumen) % #s.blumen]
			for i = -1, 1 do teil(w, 0.24, 0.24, 0.24, i * b * 0.32, -h / 2 + 0.38 + math.abs(i) * 0.06, 0.24, f, GLATT, i * 0.6 + 0.5) end
		end
	end
end

local function alleFenster(liste: { Part }, welt: string, weiter: () -> boolean)
	local bild = Kartenbild.fuer(if karte then karte:GetAttribute("Bild") :: string? else nil)
	local s = STIL[welt] or STIL.hall
	if bild and bild.fenster then -- gedämpfte Farben für Karten mit neuem Aussehen
		s = table.clone(s)
		s.rahmen, s.bank, s.stoff, s.strich = bild.fenster.rahmen, bild.fenster.bank, if s.lamellen then nil else bild.fenster.stoff, nil
	end
	local grenze = Z.FENSTERTEILE[math.clamp(stufe, 1, 3)]
	-- unten zuerst: Diese sieht man von Nahem
	table.sort(liste, function(a: Part, b: Part) return a.Position.Y < b.Position.Y end)
	for i, p in liste do
		if Z.teile >= grenze then break end
		local rund = p.Shape == WALZE
		local g = p.Size
		local dick = if rund then g.X else g.Z
		local b, h = if rund then g.Y else g.X, g.Y
		local an = p.Material == NEON
		local knapp = stufe <= 2 or Z.teile > grenze * 0.8
		-- die Walze liegt mit ihrer Achse quer zur Wand: Ihre linke Seite schaut nach draußen
		local mitte = if rund then p.CFrame * CFrame.Angles(0, -PI / 2, 0) else p.CFrame
		fenster(mitte * CFrame.new(0, 0, dick / 2), b, h, rund, an, p.Color, s, knapp)
		if dick > 0.6 then fenster(mitte * CFrame.Angles(0, PI, 0) * CFrame.new(0, 0, dick / 2), b, h, rund, an, p.Color, s, knapp) end -- geht durch die ganze Wand: auch von innen
		if i % 8 == 0 and not weiter() then return end
	end
end

-- ---------- Netze ----------
-- Fischernetze an den Hafenwänden: Auf der Karte hängt nur eine grüne Platte. Hier wird daraus ein Geflecht aus Seilen mit Schwimmern.
Z.NETZTEILE = { 0, 160, 420 }
local versteckt: { [BasePart]: boolean } = {}
local gemalt: { SurfaceGui } = {} -- Bestien auf Bannern und Hochhäusern
local SEIL, TAU = c(104, 146, 124), c(206, 170, 106)
local function alleNetze(liste: { BasePart }, weiter: () -> boolean)
	local grenze = Z.teile + Z.NETZTEILE[math.clamp(stufe, 1, 3)]
	local masche = if stufe >= 3 then 0.95 else 1.7
	for i, p in liste do
		if Z.teile > grenze then break end
		local b, h, w = p.Size.X / 2, p.Size.Y / 2, p.CFrame
		for _, s in { -1, 1 } do -- die beiden Schrägen
			local n = math.floor((b + h) / masche)
			for k = -n, n do
				local d = k * masche
				local x0, x1 = math.max(-b, d - h), math.min(b, d + h)
				if x1 - x0 > 0.2 then
					local x = (x0 + x1) / 2
					teil(w, (x1 - x0) * 1.4142, 0.075, 0.075, x, s * (x - d), s * 0.03, SEIL, GLATT, s * PI / 4)
				end
			end
		end
		teil(w, 2 * b + 0.4, 0.17, 0.17, 0, h, 0.06, TAU, GLATT, nil, WALZE)
		for k = -1, 1 do teil(w, 0.55, 0.42, 0.42, k * b * 0.8, h + (if k == 0 then -0.08 else 0), 0.12, if k == 0 then c(240, 240, 232) else c(240, 112, 40), GLATT, nil, WALZE) end
		p.LocalTransparencyModifier = 1
		versteckt[p] = true
		if i % 3 == 0 and not weiter() then return end
	end
end

-- ---------- Papierwände ----------
-- Schiebewände im Kirschgarten: Auf der Karte ist es eine helle Platte mit einem Balken. Hier bekommt sie Rahmen und Gitter aus dunklem Holz.
Z.PAPIERTEILE = { 0, 240, 480 }
local HOLZ = c(92, 58, 44)
-- Stäbe je Wand bei diesem Abstand: senkrecht, waagerecht. Die Zahl der Reihen ist immer gerade – in der Mitte sitzt schon der Balken der Karte.
local function gitter(p: BasePart, weit: number): (number, number)
	return math.max(1, math.round(p.Size.X / weit)) - 1, 2 * math.max(1, math.round(p.Size.Y / (2.5 * weit))) - 1
end
local function allePapierwaende(liste: { BasePart }, weiter: () -> boolean)
	local darf = Z.PAPIERTEILE[math.clamp(stufe, 1, 3)]
	-- Der Kirschgarten hat 41 solche Wände: lieber überall ein Gitter mit etwas größeren Feldern als bei der Hälfte gar keins
	local weit = if stufe >= 3 then 0.95 else 1.5
	while weit < 4 do
		local zahl = 0
		for _, p in liste do
			local n, m = gitter(p, weit)
			zahl += (n + m - 1 + 4) * (if p.Size.Z > 0.6 then 2 else 1)
		end
		if zahl <= darf then break end
		weit *= 1.12
	end
	local grenze = Z.teile + darf
	table.sort(liste, function(a: BasePart, b: BasePart) return a.Position.Y < b.Position.Y end)
	for i, p in liste do
		if Z.teile > grenze then break end
		local b, h, dick = p.Size.X, p.Size.Y, p.Size.Z
		local n, m = gitter(p, weit)
		for _, dreh in if dick > 0.6 then { 0, PI } else { 0 } do -- steckt sie quer durch das ganze Haus, sieht man sie von beiden Seiten
			local w = p.CFrame * CFrame.Angles(0, dreh, 0) * CFrame.new(0, 0, dick / 2)
			for k = 1, n do teil(w, 0.08, h, 0.06, (k / (n + 1) - 0.5) * b, 0, 0.04, HOLZ) end
			for k = 1, m do
				if k ~= (m + 1) / 2 then teil(w, b, 0.08, 0.05, 0, (k / (m + 1) - 0.5) * h, 0.04, HOLZ) end
			end
			for _, t in { -1, 1 } do
				teil(w, 0.2, h + 0.36, 0.14, t * (b / 2 + 0.08), 0, 0.05, HOLZ)
				teil(w, b + 0.2, 0.2, 0.13, 0, t * (h / 2 + 0.08), 0.05, HOLZ)
			end
		end
		if i % 5 == 0 and not weiter() then return end
	end
end

-- ---------- Leuchttafeln ----------
type Tafel = { p: BasePart, seite: Enum.NormalId, vorn: Vector3, nr: number, striche: { BasePart }, gui: SurfaceGui?, takt: ((number) -> ())?, an: boolean, weit: number, andere: Tafel?, ab: number, malt: boolean? }
local tafeln: { Tafel } = {}
local tafelAn: (t: Tafel, an: boolean) -> ()
function tafelAn(t: Tafel, an: boolean)
	if t.an == an then return end
	t.an = an
	if an and not t.gui then
		if t.malt then return end
		-- Eine Tafel zu malen dauert so lange wie ein halbes Bild: in Häppchen, solange bleiben die einfachen Striche stehen
		t.malt = true
		local meiner = lauf
		task.spawn(function()
			local zeit = Leistung.bauzeit(function(): boolean return lauf == meiner and t.p.Parent ~= nil end)
			local g, takt = Leuchttafel.haengen(t.p, t.nr, t.p, t.seite, zeit.weiter)
			t.malt = false
			if lauf ~= meiner or not t.p.Parent then
				g:Destroy()
				return
			end
			t.gui, t.takt = g, takt
			local soll = t.an
			t.an = not soll
			tafelAn(t, soll)
		end)
		return
	end
	if t.gui then t.gui.Enabled = an end
	-- Die einfachen Leuchtstriche davor gehören zur Tafel ohne Bild
	local rueck = t.andere -- am Dachbild ragen sie aus beiden Seiten: weg, solange eine davon leuchtet
	for _, s in t.striche do s.LocalTransparencyModifier = if an or (rueck and rueck.an) then 1 else 0 end
end
local function alleTafeln(bretter: { BasePart }, striche: { BasePart }, weiter: () -> boolean)
	for i, p in bretter do
		local g = p.Size
		if g.X < 2 or g.Y < 1.2 then continue end
		local eigene = {}
		for _, s in striche do
			local o = p.CFrame:PointToObjectSpace(s.Position)
			if math.abs(o.X) < g.X / 2 and math.abs(o.Y) < g.Y / 2 and math.abs(o.Z) < 0.6 then table.insert(eigene, s) end
		end
		local nr = 1 + i * 3 + math.floor(math.abs(p.Position.X + p.Position.Z * 3))
		local vorne: Tafel = { p = p, seite = Enum.NormalId.Back, vorn = -p.CFrame.LookVector, nr = nr, striche = eigene, gui = nil, takt = nil, an = false, weit = 0, ab = 0 }
		table.insert(tafeln, vorne)
		if p.Name == "Dachbild" then -- steht frei auf dem Dach: zwei Seiten
			local hinten: Tafel = { p = p, seite = Enum.NormalId.Front, vorn = p.CFrame.LookVector, nr = nr + 1, striche = eigene, gui = nil, takt = nil, an = false, weit = 0, andere = vorne, ab = 0 }
			vorne.andere = hinten
			table.insert(tafeln, hinten)
		end
		if i % 10 == 0 and not weiter() then return end
	end
end
-- Welche sind gerade an? Höchstens eine neue je Durchgang, damit das Malen nicht ruckelt (warten weitere, kommt der nächste Durchgang bald)
local function tafelWahl(): boolean -- true = es warten noch neue
	local cam = workspace.CurrentCamera
	if not cam or #tafeln == 0 then return false end
	local o = cam.CFrame.Position
	for _, t in tafeln do
		local d = o - t.p.Position
		t.weit = if d:Dot(t.vorn) > 0 then d.Magnitude else 1e9
	end
	table.sort(tafeln, function(a: Tafel, b: Tafel) return a.weit < b.weit end)
	local grenze = Z.TAFELN[math.clamp(stufe, 1, 3)]
	local sparsam = math.ceil(grenze * Leistung.je(1, 0.75, 0.55, 0.4))
	local neue, warten = 0, false
	for i, t in tafeln do
		local an = i <= grenze and t.weit < Leuchttafel.WEIT
		if an and i > sparsam then an = t.an and select(2, cam:WorldToViewportPoint(t.p.Position)) end -- „Auto“ entlastet: Wer gerade zu sehen ist, geht nicht vor den Augen aus
		if t.malt then
			neue += 1 -- wird gerade gemalt
		elseif an and not t.gui then
			if neue >= 1 then
				warten = true
				continue
			end
			neue += 1
		end
		tafelAn(t, an)
	end
	return warten
end
-- Weiche Entlastung für „Auto“: Wandbilder und Banner haben zusammen Tausende kleiner Stücke – sie hören etwas früher auf. Umgestellt wird ein Bild nur,
-- solange es nicht im Blick ist: Es verschwindet nie vor den Augen.
local weitVoll: { [SurfaceGui]: number } = {}
function Z.weiten()
	local f = Leistung.je(1, 0.85, 0.72, 0.6)
	local cam = workspace.CurrentCamera
	if not cam or f == 1 and next(weitVoll) == nil then return end
	for _, liste in { Graffiti.haengt, gemalt } do
		for _, g in liste do
			local voll = weitVoll[g] or g.MaxDistance
			if voll <= 0 then continue end
			local soll = voll * f
			if math.abs(g.MaxDistance - soll) < 0.01 then continue end
			local p = g.Adornee
			if p and p:IsA("BasePart") then
				local _, sichtbar = cam:WorldToViewportPoint(p.Position)
				local d = (p.Position - cam.CFrame.Position).Magnitude
				if sichtbar and d > math.min(soll, g.MaxDistance) - 6 and d < voll + 10 then continue end
			end
			weitVoll[g] = if f == 1 then nil else voll
			g.MaxDistance = soll
		end
	end
end
-- Jedes Bild ein paar: Früher liefen alle neun im selben Bild (20-mal je Sekunde ein kurzer Stocker). Jede hat ihren eigenen Zeitpunkt, die nahen 20-mal
-- je Sekunde, die fernen 10-mal. „Auto“ entlastet: weniger Tafeln, seltener
Z.JE_BILD = 3
local function tafelTakt()
	local cam = workspace.CurrentCamera
	if not cam then return end
	local zeit, n, dran = os.clock(), 0, 0
	local bewegt = Leistung.je(Z.BEWEGT, 6, 4, 3)
	local langsamer = Leistung.je(1, 1, 1.5, 2)
	for _, t in tafeln do
		if n >= bewegt or dran >= Z.JE_BILD or t.weit > 80 then break end -- der Reihe nach: die nächsten zuerst
		local f = t.takt
		if t.an and f then
			if zeit < t.ab then
				n += 1 -- war eben erst dran
				continue
			end
			local _, sichtbar = cam:WorldToViewportPoint(t.p.Position)
			if sichtbar then
				n += 1
				dran += 1
				t.ab = zeit + (if t.weit < 40 then 0.05 else 0.1) * langsamer
				f(zeit)
			end
		end
	end
end

-- ---------- Aufbau ----------
local function abbauen()
	lauf += 1
	if ordner then ordner:Destroy() end
	ordner = nil
	Graffiti.weg()
	for _, g in gemalt do g:Destroy() end
	table.clear(gemalt)
	table.clear(weitVoll)
	for _, t in tafeln do
		tafelAn(t, false)
		if t.gui then t.gui:Destroy() end
	end
	table.clear(tafeln)
	for p in versteckt do p.LocalTransparencyModifier = 0 end
	table.clear(versteckt)
	Z.teile, Z.fertig = 0, false
	Bodenlicht.zahl, Bodenlicht.schein = 0, 0
	Bodenlicht.farbe(nil)
end

-- Kriegsbanner an den Häusern (server/Fassade.luau) und das Riesenbild an den Hochhäusern hinter der Mauer (server/Weltding.luau)
local function bestien(banner: { BasePart }, riesen: { BasePart }, weiter: () -> boolean)
	table.sort(banner, function(a: BasePart, b: BasePart): boolean -- wo gekämpft wird, zuerst: Die Mitte der Karte liegt im Ursprung
		local u, v = a.Position.X ^ 2 + a.Position.Z ^ 2, b.Position.X ^ 2 + b.Position.Z ^ 2
		if math.abs(u - v) > 0.01 then return u < v end
		return a.Position.X + a.Position.Y * 0.01 < b.Position.X + b.Position.Y * 0.01
	end)
	for i, p in banner do
		if i > Z.BANNER[stufe] then break end
		local teile = string.split(tostring(p:GetAttribute("Wappen")), " ")
		local g = Wappen.auf(p, Enum.NormalId.Back, teile[1], teile[2] or "weiss", 1, { gross = 1.04, y = 0.42, weit = 90 }, weiter)
		if g then table.insert(gemalt, g) end
		if not weiter() then return end
	end
	for _, p in riesen do
		local tier = Wappen.TEAM[if p.Position.X < 0 then 1 else 2]
		local g = Wappen.auf(p, Enum.NormalId.Right, tier.motiv, tier.farben, stufe - 1, { gross = 1.02, dreh = tier.hoch, licht = 0, hell = 1.5, weit = 420, ohne = { nebel = true } }, weiter)
		if g then table.insert(gemalt, g) end
		if not weiter() then return end
	end
end

local function bauen(k: Instance, welt: string)
	local meiner = lauf
	-- Die Karte kommt über viele Bilder verteilt an: warten, bis eine halbe Sekunde lang nichts mehr dazukommt
	local seit, ende = os.clock(), os.clock() + 15
	local horcher = k.DescendantAdded:Connect(function() seit = os.clock() end)
	local function geduld(): number -- stockt die Übertragung, fehlt noch etwas (Zahl: server/Karten.luau): dann bis zu 4 Sekunden warten
		local zier = k:FindFirstChild("Zierde")
		return if zier and #zier:GetChildren() < (tonumber(zier:GetAttribute("Zahl")) or 0) then 4 else 0.5
	end
	while os.clock() - seit < geduld() and os.clock() < ende and lauf == meiner do task.wait(0.1) end
	horcher:Disconnect()
	if lauf ~= meiner or not k.Parent then return end
	local zeit = Leistung.bauzeit(function(): boolean return lauf == meiner and k.Parent ~= nil end)
	local weiter = zeit.weiter
	local f = Instance.new("Folder")
	f.Name = "Zierwerk"
	f.Parent = workspace
	ordner = f
	saat = 11
	local boden: BasePart? = nil
	local grund: Bodenlicht.Teile = { koerper = {}, leuchten = {}, striche = {}, krater = {} }
	local scheiben: { Part }, bretter: { BasePart }, striche: { BasePart }, netze: { BasePart } = {}, {}, {}, {}
	local papier: { BasePart }, mitte = {}, false
	local bildhoehe = Mittelbild.HOEHE
	local traeger: { BasePart } = {}
	local banner: { BasePart }, riesen: { BasePart } = {}, {}
	for i, t in k:GetDescendants() do
		if t:IsA("BasePart") then
			local n = t.Name
			if t:GetAttribute("Hausboden") and math.abs(t.Position.X) < 28 and math.abs(t.Position.Z) < 28 then bildhoehe = Mittelbild.TIEF end
			if n == "Boden" then
				boden = t
			elseif t.CanCollide then
				-- Bauwerke im Raketenkrieg kommen und gehen (Raketen.luau): Ihr Schatten bliebe liegen, wenn sie fallen
				if n == "Kern" or t:GetAttribute("Team") == nil then table.insert(grund.koerper, t) end
			elseif n == "Fenster" and t:IsA("Part") then
				table.insert(scheiben, t)
			elseif n == "Werbetafel" or n == "Dachbild" then
				table.insert(bretter, t)
			elseif n == "Netz" and t.Size.Z < 0.25 and t.Size.Y > 1.5 then
				table.insert(netze, t)
			elseif n == "Papierwand" then
				table.insert(papier, t)
			elseif n == "Fassade" and t:GetAttribute("Graffiti") then
				table.insert(traeger, t)
			elseif n == "Fassade" and t:GetAttribute("Wappen") then
				table.insert(banner, t)
			elseif n == "Grossbild" then
				table.insert(riesen, t)
			elseif n == "Mittelfeld" then
				mitte = true
			elseif n == "Kratergrund" then
				table.insert(grund.krater, t)
			else
				if n == "Tafelschrift" or n == "Dachschrift" then table.insert(striche, t) end
				-- (Leuchtendes in den Zimmern – Name „Raum“ – steht hinter der Wand, nicht am Fuß des Hauses)
				if t.Material == NEON and t.Transparency < 0.5 and n ~= "Raum" then table.insert(if t.Position.Y < 0.25 then grund.striche else grund.leuchten, t) end
			end
		end
		if i % 250 == 0 and not weiter() then return end
	end
	if boden then
		Bodenlicht.farbe((Kartenbild.roh(boden)))
		Bodenlicht.bauen(boden, grund, Lighting.ClockTime < 6 or Lighting.ClockTime > 18, stufe, f, weiter)
		if lauf ~= meiner then return end
	end
	if mitte then
		Mittelbild.legen(welt, f, weiter, stufe, bildhoehe)
		if not weiter() then return end
		-- Drache und Hai vor den Mauern der Teams. Im Raketenkrieg liegen sie vor den Basen (Basenbild.luau)
		local breite, tiefe = tonumber(k:GetAttribute("Breite")), tonumber(k:GetAttribute("Tiefe"))
		if breite and tiefe and breite < 400 then Wappen.teamseiten(grund.koerper, breite, tiefe, welt, stufe, Mittelbild.HOEHE, f, weiter) end
		if not weiter() then return end
	end
	-- Auch die Fabriken und Häuser weit hinter der Mauer haben „Fenster“: Dort sähe niemand die Sprossen
	if boden then
		local mx, mz = boden.Size.X / 2 - 24, boden.Size.Z / 2 - 24 -- die Bodenplatte steht 30 Studs über die Arena hinaus
		for i = #scheiben, 1, -1 do
			local o = scheiben[i].Position - (boden :: BasePart).Position
			if math.abs(o.X) > mx or math.abs(o.Z) > mz then table.remove(scheiben, i) end
		end
	end
	alleFenster(scheiben, welt, weiter)
	if lauf ~= meiner then return end
	alleNetze(netze, weiter)
	if lauf ~= meiner then return end
	allePapierwaende(papier, weiter)
	if lauf ~= meiner then return end
	Graffiti.alle(traeger, welt, stufe, weiter)
	if lauf ~= meiner then return end
	bestien(banner, riesen, weiter)
	if lauf ~= meiner then return end
	if #bretter > 0 then Leuchttafel.vorbereiten(weiter) end
	if lauf ~= meiner then return end
	alleTafeln(bretter, striche, weiter)
	if lauf ~= meiner then return end
	Z.sekunden = zeit.sekunden()
	Z.fertig = true
end

-- Nachsehen, ob sich Karte oder Grafikstufe geändert haben
function Z.pruefen()
	local k, s = workspace:FindFirstChild("Karte"), Leistung.stufe
	if k == karte and s == stufe then return end
	local welt = k and k:GetAttribute("Welt")
	if k and type(welt) ~= "string" then return end -- die Angabe kommt gleich
	karte, stufe = k, s
	abbauen()
	if k and k:GetAttribute("Ebenen") then
		Z.fertig = true -- die Karte mit mehreren Stockwerken bringt alles selbst mit
	elseif k and s >= 2 then
		task.spawn(bauen, k, welt :: string)
	end
end

function Z.start()
	Bodenlicht.start()
	local zeit, wahl = 0, 0
	RunService.Heartbeat:Connect(function(dt: number)
		zeit += dt
		wahl += dt
		if zeit > 0.25 then
			zeit = 0
			Z.pruefen()
		end
		if wahl > 0.35 then
			wahl = if tafelWahl() then 0.25 else 0
			Z.weiten()
		end
		tafelTakt()
	end)
end

return Z
