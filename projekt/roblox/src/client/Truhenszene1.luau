--!strict
-- Besondere Filmteile der GEWÖHNLICHEN Truhe (Stufe 1, Blechkiste): ein Bretterschuppen mit zwei Laternen. Die Kiste klappert, ihr Bügel springt auf, das
-- Schloss plumpst herunter, der Deckel knallt auf. Zum Schluss fällt sie einfach in ihre Bretter auseinander. Kurz und trocken.
-- Zeiten, Farben und Töne: Truhen.luau, Eintrag „gewoehnlich“ (eigene Werte dort unter „eigen“). Was hier stehen darf, erklärt Truhenhilfe.luau („Szene“).
local RS = game:GetService("ReplicatedStorage")
local Truhen = require(RS.Shared.Truhen)
local Truhenbau = require(RS.Shared.Truhenbau)
local H = require(script.Parent.Truhenhilfe)

local sin, exp, clamp, PI = math.sin, math.exp, math.clamp, math.pi
local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local WALZE, KEIL = Enum.PartType.Cylinder, Enum.PartType.Wedge
local LIEGT, ACHSE_Z = W(0, 0, PI / 2), W(0, PI / 2, 0)
local SCHWARZ = Color3.new(0, 0, 0)
local WAND_R, WAND_H, BODEN = 17, 17, -0.6
local teil = H.teil

local S: H.Szene = {}

-- ---------- Der Schuppen ----------
-- Eine Laterne an ihrer Kette: { Teil, Lage gegenüber dem Haken }; sie pendelt im Film (S.bild)
local function laterne(b: H.Lauf, haken: Vector3, lang: number)
	local f, F = b.ordner :: Folder, b.st.farben
	local l: { { teil: Part, lage: CFrame } } = {}
	local function dran(g: Vector3, c: CFrame, farbe: Color3, mat: Enum.Material, form: Enum.PartType?)
		table.insert(l, { teil = teil(f, "Laterne", g, CF(haken) * c, farbe, mat, form), lage = c })
	end
	dran(V(lang, 0.07, 0.07), CF(0, -lang / 2, 0) * LIEGT, F.stahl, M.Metal, WALZE)
	dran(V(0.2, 0.95, 0.95), CF(0, -lang - 0.1, 0) * LIEGT, F.stahl2, M.Metal, WALZE)
	dran(V(0.9, 0.62, 0.62), CF(0, -lang - 0.6, 0) * LIEGT, F.licht, M.Neon, WALZE)
	dran(V(0.16, 0.95, 0.95), CF(0, -lang - 1.1, 0) * LIEGT, F.stahl2, M.Metal, WALZE)
	if b.stufe >= 2 then
		for i = 0, 2 do dran(V(0.07, 1, 0.07), CF(0, -lang - 0.6, 0) * W(0, i * PI * 2 / 3 + 0.5, 0) * CF(0, 0, 0.4), F.stahl, M.Metal) end
	end
	table.insert(b.eigen.laternen, { haken = haken, teile = l })
end
function S.raum(b: H.Lauf)
	local f, st, stufe = b.ordner :: Folder, b.st, b.stufe
	local F = st.farben
	local wand, boden = F.wand, F.boden
	b.eigen.laternen = {}
	-- Dielenboden, Bretterwände, Balken
	teil(f, "Boden", V(2 * WAND_R + 3, 1, 2 * WAND_R + 3), CF(0, BODEN - 0.5, 0), boden, M.WoodPlanks)
	teil(f, "Decke", V(1, 2 * WAND_R + 3, 2 * WAND_R + 3), CF(0, WAND_H, 0) * LIEGT, wand:Lerp(SCHWARZ, 0.5), M.WoodPlanks, WALZE).CastShadow = true
	for i = 0, 7 do teil(f, "Wand", V(14.4, WAND_H + 1, 1), W(0, i * PI / 4, 0) * CF(0, WAND_H / 2 - 0.5, WAND_R + 0.5), wand, M.WoodPlanks).CastShadow = true end
	for i = 0, if stufe >= 2 then 4 else 2 do
		teil(f, "Diele", V(0.07, 0.02, 30), CF((if i % 2 == 0 then 1 else -1) * (5.6 + 2.8 * (i // 2)), BODEN + 0.01, 0), boden:Lerp(SCHWARZ, 0.5), M.Wood)
	end
	for _, w in { -0.39, 0.39, -1.18, 1.18 } do
		if stufe < 2 and math.abs(w) > 1 then continue end
		teil(f, "Pfosten", V(1.0, WAND_H, 1.0), W(0, PI - w, 0) * CF(0, WAND_H / 2 + BODEN, 16.2), F.holz4, M.Wood)
	end
	teil(f, "Balken", V(15, 0.9, 0.9), CF(0, 11.4, -16.2), F.holz4, M.Wood)
	if stufe >= 2 then
		teil(f, "Balken", V(13.4, 0.5, 0.5), CF(0, 0.6, -16.5), F.holz4, M.Wood)
		for _, s in { -1, 1 } do
			teil(f, "Balken", V(13, 0.7, 0.7), W(0, -s * PI / 4, 0) * CF(0, 11.4, -16.3), F.holz4, M.Wood)
			teil(f, "Strebe", V(0.55, 4.6, 0.55), CF(s * 4.7, 9.6, -16.1) * W(0, 0, s * 0.8), F.holz4, M.Wood)
		end
	end
	-- Podest: eine alte Kabeltrommel aus Brettern mit Eisenreifen
	teil(f, "Stufe", V(0.3, 13, 13), CF(0, BODEN + 0.15, 0) * LIEGT, boden:Lerp(SCHWARZ, 0.25), M.Wood, WALZE)
	teil(f, "Ring", V(0.2, 9.9, 9.9), CF(0, -0.2, 0) * LIEGT, F.stahl2, M.Metal, WALZE)
	teil(f, "Podest", V(0.3, 9.6, 9.6), CF(0, -0.15, 0) * LIEGT, F.holz2, M.Wood, WALZE)
	if stufe >= 2 then
		for i = -2, 2 do
			local x = i * 1.6
			teil(f, "Ritze", V(0.05, 0.02, 2 * math.sqrt(4.78 * 4.78 - x * x)), CF(x, 0, 0), F.ritze, M.Wood)
		end
	end
	if stufe >= 3 then
		for i = 0, 4 do teil(f, "Bolzen", V(0.12, 0.34, 0.34), W(0, i * PI * 2 / 5 + 0.3, 0) * CF(0, -0.02, 4.4) * LIEGT, F.stahl2, M.Metal, WALZE) end
	end
	-- Rundes Fenster hinten: Sein Rand nimmt im Film die Farbe der Seltenheit an. Davor ein altes Zahnrad als Rahmen
	local mitte = CF(0, 5.6, -15.6)
	b.halo = teil(f, "Kranz", V(0.3, 10.4, 10.4), mitte * CF(0, 0, 0.5) * ACHSE_Z, F.tief, M.Neon, WALZE)
	teil(f, "Kranzscheibe", V(0.36, 9.7, 9.7), mitte * CF(0, 0, 0.55) * ACHSE_Z, wand:Lerp(SCHWARZ, 0.45), M.SmoothPlastic, WALZE)
	teil(f, "Radkranz", V(0.4, 11.8, 11.8), mitte * CF(0, 0, 0.3) * ACHSE_Z, F.stahl, M.CorrodedMetal, WALZE)
	if stufe >= 2 then
		for i = 0, 5 do teil(f, "Radzahn", V(13.4, 1.0, 0.36), mitte * CF(0, 0, 0.2) * W(0, 0, i * PI / 6), F.stahl, M.CorrodedMetal) end
	end
	-- Zwei Laternen, links tiefer als rechts
	laterne(b, V(-6.6, 14, -6.2), 5.6)
	laterne(b, V(7.2, 14, -7.6), 6.9)
	-- Unter jeder Laterne ein weicher Lichtkegel, in dem der Staub tanzt
	if stufe >= 2 then
		for i, l in b.eigen.laternen do
			local p = l.teile[3].teil
			local s = Instance.new("Beam")
			s.Name = "Laternenschein"
			s.Attachment0, s.Attachment1 = H.punkt(p, V(-0.4, 0, 0)), H.punkt(p, V(-9.5, 0, 0))
			s.Width0, s.Width1, s.FaceCamera, s.Segments = 0.7, 6.5, true, 2
			s.Color = ColorSequence.new(F.hell, F.licht)
			s.Transparency = H.kurve(0, 0.72, 0.5, 0.9, 1, 1)
			s.LightEmission, s.LightInfluence, s.Brightness = 1, 0, if i == 1 then 0.8 else 0.7
			s.Parent = p
		end
	end
	-- Gerümpel: Fass, Kisten, Sack
	local function fass(x: number, z: number, r: number, h: number)
		local c = CF(x, BODEN + h / 2, z)
		teil(f, "Fass", V(h, r * 1.8, r * 1.8), c * LIEGT, F.holz2, M.Wood, WALZE)
		teil(f, "Fass", V(h * 0.55, r * 2, r * 2), c * LIEGT, F.holz, M.Wood, WALZE)
		if stufe >= 2 then
			for _, s in { -1, 1 } do teil(f, "Reif", V(0.16, r * 2.04, r * 2.04), c * CF(0, s * h * 0.29, 0) * LIEGT, F.stahl2, M.Metal, WALZE) end
			teil(f, "Reif", V(0.1, r * 1.9, r * 1.9), c * CF(0, h * 0.47, 0) * LIEGT, F.stahl, M.Metal, WALZE)
		end
	end
	local function stapel(c: CFrame, g: number, farbe: Color3)
		teil(f, "Kasten", V(g, g, g), c * CF(0, g / 2, 0), farbe, M.WoodPlanks)
		if stufe >= 2 then
			for _, y in { 0.09, 0.91 } do teil(f, "Leiste", V(g + 0.14, g * 0.16, g + 0.14), c * CF(0, y * g, 0), F.holz4, M.Wood) end
			teil(f, "Leiste", V(g * 0.95, g * 0.15, g + 0.1), c * CF(0, g / 2, 0) * W(0, 0, 0.72), F.holz4, M.Wood)
		end
	end
	fass(-8.6, -7.4, 1.35, 3.2)
	stapel(CF(8.7, BODEN, -7.6) * W(0, 0.35, 0), 2.7, F.holz)
	if stufe >= 2 then
		stapel(CF(8.5, BODEN + 2.75, -7.8) * W(0, -0.18, 0), 1.8, F.holz3)
		fass(-10.9, -5.4, 1.05, 2.3)
	end
	if stufe >= 3 then
		local sack = teil(f, "Sack", V(2.1, 1.7, 1.7), CF(-6.6, BODEN + 0.7, -9.2) * W(0, 0.4, 0.12), F.samt, M.Leather)
		local rund = Instance.new("SpecialMesh")
		rund.MeshType = Enum.MeshType.Sphere
		rund.Parent = sack
		teil(f, "Sack", V(0.5, 0.42, 0.42), CF(-6.75, BODEN + 1.62, -9.2) * W(0, 0, 1.3), F.seil, M.Leather, WALZE)
	end
end

-- ---------- Ablauf ----------
-- Zeit des Films, zu der der Deckel anschlägt (erster Umkehrpunkt seiner Feder)
local function anschlag(b: H.Lauf): number
	local d = b.st.deckel
	return b.ab.oeffnen + PI / (d.tempo * math.sqrt(math.max(0.01, 1 - d.federn * d.federn)))
end
function S.planen(b: H.Lauf, am: (number, () -> ()) -> ())
	local ab, sek, e = b.ab, b.sek, b.eigen
	e.wann = { stoss = {} :: { { zeit: number, stark: number } } }
	e.knall = anschlag(b)
	table.insert(e.wann.stoss, { zeit = ab.ankunft + sek.ankunft * 0.62, stark = 1 })
	for i, r in b.st.rucke do
		local zeit = ab.spannung + r.ab * sek.spannung
		table.insert(e.wann.stoss, { zeit = zeit, stark = r.stark })
		-- der Deckel klappt zweimal gegen das Schloss
		for k = 1, 2 do am(zeit + r.sek * 0.5 * k, function() H.klang(b, "klappern", 0.92 + 0.1 * i + 0.06 * k, 1 / k) end) end
	end
	table.insert(e.wann.stoss, { zeit = e.knall, stark = 1.2 })
	am(ab.schloss + sek.schloss * 0.3, function() H.klang(b, "buegel") end)
	am(e.knall, function()
		H.klang(b, "deckelknall")
		H.spruehen(b, "staub", 0.8)
		b.beben = math.max(b.beben, 0.8)
	end)
	am(ab.abschluss + sek.abschluss * 0.42, function() H.spruehen(b, "staub", 1.2) end)
end

-- Wie stark zittert Loses gerade? Jeder Stoß klingt schnell ab
local function zittern(b: H.Lauf, t: number, sek: number): number
	local z = 0
	for _, x in b.eigen.wann.stoss do
		if t >= x.zeit then z += x.stark * exp(-(t - x.zeit) / sek) end
	end
	return if b.ruhig then z * 0.4 else z
end
-- Dreht um einen Punkt der Truhe
local function um(p: Vector3, d: CFrame): CFrame return CF(p) * d * CF(-p) end

function S.lage(b: H.Lauf, t: number, c: CFrame, lage: Truhenbau.Lage): (CFrame, Truhenbau.Lage)
	local ab, sek, form = b.ab, b.sek, b.form
	local kurz, lang = zittern(b, t, 0.11), zittern(b, t, 0.3)
	-- Der Deckel schlägt an: Die ganze Kiste ruckt nach hinten und fällt zurück
	local k = t - b.eigen.knall
	if k > 0 and k < 0.5 then
		local tiefe = form.kante.Y
		c = c * CF(0, 0, -tiefe) * W(-0.085 * exp(-k * 7) * math.abs(sin(k * PI / 0.25)), 0, 0) * CF(0, 0, tiefe)
	end
	-- Deckel klappert bei jedem Ruck zweimal: auf bis zum Anschlag am Schloss, zu mit einem Schlag
	if t < ab.oeffnen then
		local auf = 0
		for _, r in b.st.rucke do
			local s = (t - ab.spannung - r.ab * sek.spannung) / r.sek
			if s > 0 and s < 1 then auf = math.max(auf, math.abs(sin(s * 2 * PI)) * 0.1 * math.min(1, r.stark) * (1 - 0.45 * s)) end
		end
		lage.auf = auf
	end
	-- Schloss: hängt am Bügel und schlenkert; dann springt der Bügel auf und es plumpst herunter
	local mitte = form.schloss.Position
	local oese = mitte + V(0, 0.56, -0.08)
	local pendeln = um(oese, W(-0.5 * (lage.auf or 0) + 0.1 * lang * math.abs(sin(t * 21)), 0, 0.26 * lang * sin(t * 26)))
	local s = (t - ab.schloss) / sek.schloss
	local offen = clamp((s - 0.3) / 0.16, 0, 1)
	local r = t - ab.schloss - sek.schloss * 0.45
	local schloss = pendeln
	if r > 0 then
		local x, y, z, flach, tief = 0, 0, 0, 0, form.schlossTief
		if r < 0.34 then
			local u = r / 0.34
			y, z, flach = tief * u + 1.75 * u * (1 - u), 0.75 * u, 0.55 * u * u
			x = 0.1 * u
		else
			-- ein trockener Hüpfer, dann liegt es auf dem Rücken
			local u = math.min(1, (r - 0.34) / 0.34)
			y, z, flach = tief + 0.26 * 4 * u * (1 - u), 0.75 + 0.5 * u, 0.55 + 0.45 * H.aus(u)
			x = 0.1 + 0.16 * u
		end
		schloss = CF(mitte + V(x, y, z)) * W(0, 0.35 * flach, 0) * W(-PI / 2 * flach, 0, 0.16 * sin(math.min(1, r / 0.68) * PI * 2)) * CF(-mitte)
		-- es liegt auf dem Podest, nicht auf der Kiste: Nickt sie, bleibt es liegen
		schloss = schloss:Lerp(c:Inverse() * CF(Truhen.ORT) * schloss, math.min(1, r / 0.34))
	elseif s > 0 then
		schloss = CF(0, 0.05 * sin(clamp(s / 0.3, 0, 1) * PI), 0) * pendeln -- es zuckt, bevor es nachgibt
	end
	lage.schloss = schloss
	-- Überwurf: klappt hoch, sobald das Schloss fort ist, und schlägt mit dem Deckel nach
	local hoch = H.feder(t - ab.schloss - sek.schloss * 0.55, 16, 0.42) * 2.0 + (if t > ab.oeffnen then 0.3 * lang * sin(t * 24) else 0.04 * lang * math.abs(sin(t * 26)))
	local flick = V(0.89, 0.98, 1.37)
	local eigen: { [string]: CFrame } = {
		buegel = schloss * um(mitte + V(-0.23, 0.5, -0.04), CF(0, 0.2 * H.aus(offen), 0) * W(0, 0.75 * H.aus(offen), 0)),
		haspe = um(V(0, 2.2, 1.49), W(-hoch, 0, 0)),
		-- der lose Blechflicken hängt an einem Nagel und scheppert
		flick = um(flick, W(-0.22 * kurz * math.abs(sin(t * 47)), 0, 0.12 * kurz * sin(t * 39))),
		gl = um(V(-2.02, 1.4, 0), W(0, 0, -math.abs(sin(t * 13)) * 0.55 * lang)),
		gr = um(V(2.02, 1.4, 0), W(0, 0, math.abs(sin(t * 12)) * 0.55 * lang)),
	}
	lage.eigen = eigen
	return c, lage
end

-- Die Laternen pendeln leise, nach jedem Stoß stärker
function S.bild(b: H.Lauf, t: number, _dt: number)
	local stoss = zittern(b, t, 0.9)
	for i, l in b.eigen.laternen do
		local c = CF(Truhen.ORT + l.haken) * W(0.05 * sin(t * 1.9 + i) + 0.05 * stoss * sin(t * 5.2 + i), 0, 0.06 * sin(t * 1.6 + i * 2) + 0.07 * stoss * sin(t * 4.7 + i * 2))
		for _, x in l.teile do x.teil.CFrame = c * x.lage end
	end
end

-- ---------- Zerfall: Sie fällt in ihre Bretter auseinander ----------
type Stueck = { teil: BasePart, ort: Vector3, dreh: CFrame, achse: Vector3, kipp: number, gier: number, v: Vector3, halb: number, ab: number, weg: number, g: Vector3 }
local function losreissen(b: H.Lauf): { Stueck }
	local l: { Stueck } = {}
	local F = b.st.farben
	local truhe = b.truhe :: Truhenbau.Truhe
	local e = b.st.eigen :: any
	local function dazu(p: BasePart, mal: number)
		local i = #l + 1
		local z1, z2, z3 = (i * 0.618) % 1, (i * 0.377 + 0.3) % 1, (i * 0.271 + 0.6) % 1
		local c = p.CFrame
		local ort, g = c.Position - Truhen.ORT, p.Size
		-- die dünnste Seite zeigt am Ende nach oben: So liegen Bretter flach
		local a = if g.X <= g.Y and g.X <= g.Z then c.RightVector elseif g.Y <= g.Z then c.UpVector else c.LookVector
		if a.Y < 0 then a = -a end
		local achse = a:Cross(V(0, 1, 0))
		local weg = V(ort.X, 0, ort.Z)
		-- was schon oben ist (Deckel), bekommt keinen Schwung nach oben: Es soll fallen, nicht schweben
		weg = if weg.Magnitude > 0.15 then weg.Unit else V(z1 - 0.5, 0, 1).Unit
		table.insert(l, {
			teil = p, ort = ort, dreh = c.Rotation, achse = if achse.Magnitude > 0.01 then achse.Unit else V(1, 0, 0), kipp = math.acos(clamp(a.Y, -1, 1)), gier = (z2 - 0.5) * 1.6,
			v = (weg * (e.weit[1] + (e.weit[2] - e.weit[1]) * z1) + V((z3 - 0.5) * 2, e.hoch * z2 * clamp(1 - ort.Y / 4, 0, 1), 0)) * mal, halb = math.min(g.X, g.Y, g.Z) / 2, ab = 0.05 * z3, weg = 0.62 + 0.2 * z2, g = g,
		})
	end
	local function splitter(q: Part, mal: number)
		dazu(q, mal)
		table.insert(b.splitter, { teil = q, ab = b.t, ort = l[#l].ort, v = V(), g = q.Size, cf = l[#l].dreh, w = V() })
	end
	-- Aus einem großen Teil werden vier Leisten seines Randes: von einem Kasten bleiben die Bretter, von einer Platte ihr Rahmen
	local function rahmen(p: BasePart, hoch: number, breit: number)
		local c, g = p.CFrame, p.Size
		for k = 1, 4 do
			if b.stufe < 2 and k == 2 then continue end
			local s = if k % 2 == 1 then 1 else -1
			local q = teil(b.ordner :: Folder, "Splitter", if k <= 2 then V(g.X, hoch, breit) else V(breit, hoch, g.Z - 2 * breit), CF(), p.Color, p.Material)
			q.CFrame = c * (if k <= 2 then CF(0, 0, s * (g.Z - breit) / 2) else CF(s * (g.X - breit) / 2, 0, 0))
			splitter(q, 1)
		end
	end
	local platten = 0
	for _, s in truhe.stuecke do
		local p = s.teil
		local g = p.Size
		if math.max(g.X, g.Y, g.Z) < e.winzig then
			p:Destroy() -- Nieten und Nägel: in der Bewegung sieht sie niemand, sie kosten nur
		elseif g.X > 2 and g.Z > 1.4 then
			-- Kasten, Platten, Schatz und Glut: Was innen war, ist fort
			if p.Shape == Enum.PartType.Block and p.Color ~= F.ritze and p.Material ~= M.Neon and not p:FindFirstChildOfClass("SpecialMesh") then
				if g.Y > 0.3 then rahmen(p, g.Y, 0.16) else
					platten += 1
					if platten % 2 == 1 then rahmen(p, g.Y, 0.3) end
				end
			end
			p.Transparency = 1
		else
			dazu(p, if s.gruppe == "s" or s.gruppe == "buegel" then 0 else 1)
		end
	end
	-- dazu Späne aus frischem Holz
	for i = 1, b.st.splitter.zahl[b.stufe] do
		local z1, z2 = (i * 0.618) % 1, (i * 0.377) % 1
		local s = b.st.splitter.klein + (b.st.splitter.gross - b.st.splitter.klein) * z1 * z1
		local q = teil(b.ordner :: Folder, "Splitter", V(s, 0.07, 0.1), CF((z1 - 0.5) * 3.4, 0.5 + 2.4 * z2, (((i * 0.271) % 1) - 0.3) * 2.6) * W(i, i * 2, i * 3), if i % 2 == 0 then F.kratzer else F.holz3, M.Wood, if i % 3 == 0 then KEIL else nil)
		splitter(q, 1.35)
	end
	return l
end
function S.zerfall(b: H.Lauf, k: number): boolean
	local e = b.eigen
	if not e.bretter then e.bretter = losreissen(b) end
	local fall = (b.st.eigen :: any).fall
	local zeit = k * b.sek.abschluss
	for i = #e.bretter, 1, -1 do
		local x = e.bretter[i] :: Stueck
		local p = x.teil
		local s = zeit - x.ab * b.sek.abschluss
		if s <= 0 then continue end
		local r = (k - x.weg) / (1 - x.weg - 0.01)
		if r >= 1 then
			for j, y in b.splitter do
				if y.teil == p then
					table.remove(b.splitter, j)
					break
				end
			end
			p:Destroy()
			e.bretter[i] = e.bretter[#e.bretter]
			table.remove(e.bretter)
			continue
		end
		-- Flug bis zum Boden (die Zeit bis dahin folgt aus Höhe und Schwung), danach rutscht das Brett noch ein Stück
		local h = x.ort.Y - x.halb
		local bis = if h > 0.02 then (x.v.Y + math.sqrt(x.v.Y * x.v.Y + 2 * fall * h)) / fall else 0.001
		local u = math.min(s, bis)
		local y = math.max(x.halb, x.ort.Y + x.v.Y * u - 0.5 * fall * u * u)
		local nach = s - bis
		local seite = u + (if nach > 0 then 0.1 * (1 - exp(-nach * 10)) else 0)
		if nach > 0 and nach < 0.16 then y += 0.16 * sin(nach / 0.16 * PI) * math.min(1, h) end -- hüpft einmal auf
		local flach = H.weich(s / math.max(0.12, bis))
		local g = if r > 0 then x.g * (1 - r * r) else x.g
		if r > 0 then p.Size = V(math.max(0.05, g.X), math.max(0.05, g.Y), math.max(0.05, g.Z)) end
		p.CFrame = CF(Truhen.ORT + V(x.ort.X + x.v.X * seite, y, x.ort.Z + x.v.Z * seite)) * W(0, x.gier * flach, 0) * CFrame.fromAxisAngle(x.achse, x.kipp * flach) * x.dreh
	end
	for i, m in b.muenzen do
		local r = clamp((k - 0.35 - 0.03 * i) / 0.4, 0, 1)
		if r >= 1 then m.teil.Transparency = 1 elseif r > 0 then m.teil.Size = V(0.1, 0.58, 0.58) * (1 - r * 0.9) end
	end
	return true
end
return S
