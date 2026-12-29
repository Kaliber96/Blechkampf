--!strict
-- Fertige Bauteile für die Skins (SkinTeil1 bis SkinTeil3): Köpfe, Augen, Schultern, Platten mit Fugen und Kanten, Stulpen, Stiefel, Kränze, Ketten, Schwingen, Zahnräder.
-- Alle Lagen zählen von der Mitte des Roboters aus (wie in Bau.luau): x außen, y oben, z hinten, vorn ist −z; s = −1 links, 1 rechts.
-- Maße des Grundroboters: Sohle −2,35 · Knie −1,36 · Hüfte −0,78 · Gürtel −0,56 · Brust 0,42 (Lack bis z = −0,6) · Brustlicht 0,44/−0,67 · Schultern x ±1,05, y 0,76 ·
-- Kopf Mitte 1,38 (0,6 breit, 0,67 hoch, 0,64 tief) · Augen ±0,24/1,44/−0,68 · Rückengerät z 0,5 bis 0,97.
-- Umformen kostet nichts: Erst die Grundteile nehmen (w.setze), dann neue anbauen. Jedes Bauteil baut auf „Niedrig“ nur seine Hauptform, Ränder ab „Mittel“, Nieten und Fugen auf „Hoch“.
local Werk = require(script.Parent.SkinWerk)
type Bauer = Werk.Bauer
type Zug = Werk.Zug
local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, min, PI = math.sin, math.cos, math.min, math.pi
local Fo = {}
Fo.STEHT = W(0, 0, PI / 2) -- Walze mit senkrechter Achse
Fo.VORN = W(0, PI / 2, 0) -- Walze mit Achse nach vorn: eine Scheibe, die man von vorn rund sieht

-- ---------- Kopf ----------
-- Kopf umformen. Unter einem Hut bleibt er, wie er ist: Alle Hüte sind für den runden Helm gebaut. weg = was dafür verschwindet
function Fo.kopf(w: Bauer, form: string, g: Vector3, ton: number?, weg: { string }?)
	if w.hut then return end
	w.weg({ "Antenne", "Antennenkugel" })
	w.weg(weg or { "Helmkamm", "Ohrfinne", "Ohrlicht" })
	w.setze("Kuppel", { form = form, g = g, ton = ton })
end
-- Unter einem Hut bleibt der Helm rund und reicht vorn bis z = -0,66: Gesicht und Augen, die für einen flacheren Kopf gedacht sind, rücken dann davor
Fo.HELM, Fo.HELMAUGE = -0.67, -0.7
-- Augen: gleiche Form links und rechts, dreh > 0 = außen höher (freundlich), < 0 = böse. Farbe bleibt die Leuchtfarbe; das Blinken bleibt erhalten
function Fo.augen(w: Bauer, form: string, g: Vector3, x: number, y: number, z: number, dreh: number?)
	if w.hut then z = min(z, Fo.HELMAUGE) end
	for i, n in { "AugeL", "AugeR" } do
		local s = if i == 1 then -1 else 1
		w.setze(n, { form = form, g = g, cf = CF(x * s, y, z) * (if form == "z" then Fo.VORN else W(0, 0, (dreh or 0) * s)) })
	end
end
-- Visier: das dunkle Gesicht. Mit Hut verschwindet der Helmkamm des Grundroboters, er liefe sonst quer darüber
function Fo.visier(w: Bauer, form: string, g: Vector3, cf: CFrame, farbe: Color3?)
	if w.hut then
		w.weg({ "Helmkamm" })
		cf = CF(0, 0, min(0, Fo.HELM - (cf.Position.Z - (if form == "z" then g.Y else g.Z) / 2))) * cf
	end
	w.setze("Gesicht", { form = form, g = g, cf = cf, farbe = farbe })
end

-- ---------- Platten ----------
export type Platte = { farbe: Color3?, ton: number?, mat: Enum.Material?, glanz: number?, rand: Color3?, randMat: Enum.Material?, breit: number?, fuge: Color3?, nieten: Color3? }
-- Panzerplatte (Außenseite −z der Lage): Lack oder eigene Farbe, dahinter ein etwas größerer Rand, davor eine Fuge und zwei Nieten. Bis zu 5 Teile
function Fo.platte(w: Bauer, glied: string, form: string, g: Vector3, cf: CFrame, o: Platte)
	if o.farbe then w.n(glied, form, g, cf, o.farbe, o.mat, nil, o.glanz) else w.l(glied, form, g, cf, o.ton) end
	local b = o.breit or 0.05
	if o.rand and w.stufe >= 2 then w.n(glied, form, V(g.X + 2 * b, g.Y + 2 * b, g.Z * 0.7), cf * CF(0, 0, g.Z * 0.3), o.rand, o.randMat or M.Metal) end
	if w.stufe < 3 then return end
	if o.fuge then w.n(glied, "q", V(g.X * 0.78, 0.035, 0.03), cf * CF(0, -g.Y * 0.2, -g.Z / 2), o.fuge) end
	if o.nieten then
		for _, x in { -1, 1 } do w.n(glied, "k", V(0.08, 0.08, 0.08), cf * CF(g.X * 0.36 * x, g.Y * 0.32, -g.Z / 2), o.nieten, M.Metal) end
	end
end
-- Schulter: n Platten übereinander, jede weiter außen und tiefer. Die oberste ist das umgeformte Grundteil. kante = Farbe des Saums (ab Mittel, je Platte ein Teil)
function Fo.schultern(w: Bauer, n: number, form: string, g: Vector3, x: number, y: number, neig: number, o: { dx: number?, dy: number?, dn: number?, ton: number?, wechsel: number?, kante: Color3?, kanteMat: Enum.Material? }?)
	local e: any = o or {}
	w.paar(function(s, q)
		for i = 0, n - 1 do
			local cf = CF((x + i * (e.dx or 0.14)) * s, y - i * (e.dy or 0.2), 0) * W(0, 0, -(neig + i * (e.dn or 0.25)) * s)
			local ton = (e.ton or 0) + (if i % 2 == 1 then e.wechsel or -0.2 else 0)
			local gi = g * (1 - i * 0.08)
			if i == 0 then w.setze("Panzer" .. q, { form = form, g = gi, cf = cf, ton = ton }) else w.l("arm" .. q, form, gi, cf, ton) end
			if e.kante and (w.stufe >= 3 or w.stufe == 2 and i == 0) then w.n("arm" .. q, form, V(gi.X * 0.94, gi.Y * 0.3, gi.Z * 1.05), cf * CF(0, -gi.Y * 0.3, 0), e.kante, e.kanteMat or M.Metal) end
		end
	end)
	w.weg({ "Schulterlicht" })
end
-- Stulpe am Unterarm: das Grundteil der Armschiene, rund um den Arm gelegt. Die Lage zeigt mit −z zur Hand; f = wie weit vom Ellbogen (0) zur Hand (1)
function Fo.unterarm(s: number, f: number): CFrame
	local a, b = V(1.1 * s, -0.18, 0.16), V(1.04 * s, -0.1, -0.6)
	return CFrame.lookAt(a:Lerp(b, f), b + (b - a))
end
function Fo.stulpe(w: Bauer, form: string, g: Vector3, f: number, ton: number?, kante: Color3?)
	w.paar(function(s, q)
		local cf = Fo.unterarm(s, f)
		-- Walzen haben ihre Achse in x: g.X ist dann die Länge
		local dreh = if form == "z" then Fo.VORN else CF()
		w.setze("Armschiene" .. q, { form = form, g = g, cf = cf * dreh, ton = ton })
		if kante and w.stufe >= 2 then
			local d = if form == "z" then g.X / 2 else g.Z / 2
			w.n("hand" .. q, form, if form == "z" then V(0.1, g.Y + 0.1, g.Z + 0.1) else V(g.X + 0.1, g.Y + 0.1, 0.1), cf * CF(0, 0, d) * dreh, kante, M.Metal)
		end
	end)
end
-- Beine: Schenkel, Schiene und Stiefelkappe sind Grundteile; hier nur Form, Größe und Verschiebung (Grundlage: vor dem Rohr)
export type Bein = { form: string, g: Vector3, x: number?, y: number?, z: number?, dreh: CFrame?, ton: number? }
function Fo.beine(w: Bauer, schenkel: Bein?, schiene: Bein?, kappe: Bein?)
	local function eins(name: string, o: Bein?, y: number, z: number, x: number)
		if not o then return end
		local function lage(s: number): Werk.Setze
			return { form = o.form, g = o.g, cf = CF((x + (o.x or 0)) * s, y + (o.y or 0), z + (o.z or 0)) * (o.dreh or CF()), ton = o.ton }
		end
		if name == "Stiefelkappe" then w.setze(name, lage) else w.paar(function(s, q) w.setze(name .. q, lage(s)) end) end
	end
	eins("Schenkel", schenkel, -1.02, -0.1, 0.39)
	eins("Schiene", schiene, -1.63, -0.1, 0.37)
	eins("Stiefelkappe", kappe, -2.07, -0.38, 0.37)
end

-- ---------- Kantiges aus Keilen ----------
-- Klinge: ein Keil, der bei `a` (Mitte der Wurzel) so hoch ist wie `hoch` und in `b` spitz ausläuft; `oben` = Seite, zu der die Schräge zeigt, dick = Stärke quer dazu.
-- Für Hörner, Krallen, Zähne, Dornen und Knochen. Gibt Maße und Lage zurück, damit man damit auch Grundteile umformen kann.
function Fo.klingeLage(a: Vector3, b: Vector3, oben: Vector3, hoch: number, dick: number): (Vector3, CFrame)
	local weit = (b - a).Magnitude
	local h = min(hoch, weit) -- sonst gäbe es keine Spitze
	local lang = math.sqrt(weit * weit - h * h / 4)
	local hinten = (a - b).Unit
	local quer = oben:Cross(hinten).Unit
	return V(dick, h, lang), CFrame.fromMatrix(a, quer, hinten:Cross(quer), hinten) * W(math.atan2(h / 2, lang), 0, 0) * CF(0, 0, -lang / 2)
end
-- farbe = nil: Lack des Skins (ton: dunkler oder heller)
function Fo.klinge(w: Bauer, glied: string, a: Vector3, b: Vector3, oben: Vector3, hoch: number, dick: number, farbe: Color3?, mat: Enum.Material?, ton: number?): any
	local g, cf = Fo.klingeLage(a, b, oben, hoch, dick)
	return if farbe then w.n(glied, "w", g, cf, farbe, mat) else w.l(glied, "w", g, cf, ton)
end
-- Grundteil als Klinge (für w.setze); punkte gelten für die rechte Seite, links wird gespiegelt
function Fo.alsKlinge(s: number, a: Vector3, b: Vector3, oben: Vector3, hoch: number, dick: number, farbe: Color3?, ton: number?, mat: Enum.Material?): Werk.Setze
	local x = V(s, 1, 1)
	local g, cf = Fo.klingeLage(a * x, b * x, oben * x, hoch, dick)
	return { form = "w", g = g, cf = cf, farbe = farbe, ton = ton, mat = mat }
end
-- Beliebiges Dreieck aus zwei Keilen: Flughaut, Segel, Fächer, geschliffene Fläche. Zwei Maße und zwei Lagen
function Fo.dreieck(a: Vector3, b: Vector3, c: Vector3, dick: number): (Vector3, CFrame, Vector3, CFrame)
	-- die längste Seite liegt unten (b–c), von der Ecke gegenüber fällt das Lot
	local ab, bc, ca = (b - a).Magnitude, (c - b).Magnitude, (a - c).Magnitude
	if ab >= bc and ab >= ca then a, b, c = c, a, b elseif ca >= bc and ca >= ab then a, b, c = b, c, a end
	local k = (c - b).Unit
	local fuss = b + k * (a - b):Dot(k)
	local hoch, quer = (a - fuss).Unit, k:Cross((a - fuss).Unit)
	local h = (a - fuss).Magnitude
	return V(dick, h, (b - fuss).Magnitude), CFrame.fromMatrix((a + b) / 2, -quer, hoch, k), V(dick, h, (c - fuss).Magnitude), CFrame.fromMatrix((a + c) / 2, quer, hoch, -k)
end
Fo.RAUTE = W(0, 0, PI / 4) -- Platte auf die Spitze gestellt: eine Schuppe (Außenseite −z der Lage)
-- Raute als festes Teil: wie w.n oder w.l, die Lage zeigt mit −z nach außen und mit −y zur Spitze
function Fo.raute(w: Bauer, glied: string, breit: number, dick: number, cf: CFrame, farbe: Color3?, mat: Enum.Material?, ton: number?): any
	local g = V(breit, breit, dick)
	return if farbe then w.n(glied, "q", g, cf * Fo.RAUTE, farbe, mat) else w.l(glied, "q", g, cf * Fo.RAUTE, ton)
end

-- Spitzer Zacken aus zwei Keilen, Fuß in der Lage, Spitze nach +y: Ohr, Kronenzacke, Kristall
function Fo.zacke(w: Bauer, glied: string, cf: CFrame, breit: number, hoch: number, dick: number, farbe: Color3?, mat: Enum.Material?, ton: number?)
	for _, s in { -1, 1 } do
		local lage = cf * CF(breit / 4 * s, hoch / 2, 0) * W(0, -PI / 2 * s, 0)
		if farbe then w.n(glied, "w", V(dick, hoch, breit / 2), lage, farbe, mat) else w.l(glied, "w", V(dick, hoch, breit / 2), lage, ton) end
	end
end
-- Vieleck aus gekreuzten Quadern (Achse z der Lage): 2 = Quadrat, 3 = Sechseck, 4 = Achteck. breit = Abstand gegenüberliegender Seiten. Die Quader sind um ein Haar verschieden dick, damit nichts flimmert
function Fo.vieleck(w: Bauer, glied: string, cf: CFrame, zahl: number, breit: number, dick: number, farbe: Color3?, mat: Enum.Material?, ton: number?): { any }
	local l = {}
	local seite = breit * math.tan(PI / 2 / zahl)
	for i = 0, zahl - 1 do
		local g, lage = V(seite, breit, dick + 0.006 * i), cf * W(0, 0, i * PI / zahl)
		local p = if farbe then w.n(glied, "q", g, lage, farbe, mat) else w.l(glied, "q", g, lage, ton)
		if p then table.insert(l, p) end
	end
	return l
end
-- Schmales Dreieck als Paar beweglicher Keile: Spitze im Ursprung der Lage, nach +y breiter. Gibt die Bewegteile mit ihrer Lage im Dreieck zurück
function Fo.spalte(w: Bauer, glied: string, breit: number, lang: number, dick: number, farbe: Color3, mat: Enum.Material?): { { any } }
	local l = {}
	for _, s in { -1, 1 } do table.insert(l, { w.zn(glied, "w", V(dick, breit / 2, lang), farbe, mat), CFrame.fromMatrix(V(breit / 4 * s, lang / 2, 0), V(0, 0, s), V(s, 0, 0), V(0, 1, 0)) }) end
	return l
end
-- Kantiger Leib: macht aus den Eiern, Kugeln und Walzen des Grundroboters Platten, Blöcke und Keile – ohne ein einziges neues Teil. Maße je Skin, damit jeder seine eigene
-- Statur behält. gelenk = Farbe der Mechanik dazwischen, pfote = Farbe von Hand und Fuß (nil: wie gelenk). Lackteile behalten ihre Farbe, der Skin färbt sie danach selbst
export type Leib = { rumpf: Vector3, huefte: Vector3, schenkel: Vector3, schiene: Vector3, fuss: Vector3, arm: Vector3, faust: number, gelenk: Color3, pfote: Color3?, mat: Enum.Material?, raute: boolean? }
function Fo.kantig(w: Bauer, o: Leib)
	local mat, pfote = o.mat or M.Metal, o.pfote or o.gelenk
	local g, h = o.rumpf, o.huefte
	w.setze("Bauch", { form = "q", g = g })
	w.setze("Kragen", { form = "q", g = V(0.3, g.X * 0.6, g.Z * 0.86), cf = CF(0, 0.4 + g.Y / 2, 0.02) * Fo.STEHT })
	w.setze("Hals", { form = "q", g = V(0.5, 0.5, 0.54), farbe = o.gelenk, mat = mat })
	w.setze("Taille", { form = "q", g = V(0.72, h.X * 0.66, h.Z * 0.8), farbe = o.gelenk, mat = mat })
	local nr = 0
	w.setze("Balg", function()
		nr += 1
		return { form = "q", g = V(0.14, h.X * (0.88 - 0.06 * nr), h.Z * (1.06 - 0.06 * nr)), cf = CF(0, 0.02 - 0.2 * nr, -0.02) * Fo.STEHT, farbe = o.gelenk, mat = mat }
	end)
	w.setze("Becken", { form = "q", g = h, farbe = o.gelenk, mat = mat })
	w.setze("Guertelring", { form = "q", g = V(0.2, h.X * 0.94, h.Z * 1.2), farbe = o.gelenk, mat = mat })
	w.setze("Guertelstreifen", { form = "q", g = V(0.05, h.X * 0.98, h.Z * 1.26) })
	w.setze("Kugelgelenk", { form = "q", g = V(0.42, 0.42, 0.42), farbe = o.gelenk, mat = mat })
	w.setze("Oberarm", { form = "q", g = V(0.7, 0.32, 0.34), farbe = o.gelenk, mat = mat })
	w.setze("Ellbogen", { form = "q", g = V(0.34, 0.34, 0.34), farbe = o.gelenk, mat = mat })
	w.setze("Handgelenk", { form = "q", g = V(0.09, 0.38, 0.38) })
	w.setze("Knieplatte", function(s) return { form = "w", g = V(o.schiene.X * 0.8, 0.34, 0.36), cf = CF(0.37 * s, -1.34, -0.16), farbe = pfote, mat = mat } end)
	w.setze("Sohle", function(s) return { g = V(o.fuss.X * 0.92, 0.07, o.fuss.Z * 0.9), cf = CF(0.37 * s, -2.29, -0.12) } end)
	w.setze("Stiefelkappe", function(s) return { form = "w", g = V(o.fuss.X * 1.08, o.fuss.Y * 0.86, 0.52), cf = CF(0.37 * s, -2.26 + o.fuss.Y * 0.43, -0.12 - o.fuss.Z / 2 + 0.1) } end)
	for i, q in { "L", "R" } do
		local s = if i == 1 then -1 else 1
		w.setze("Unterarm" .. q, { form = "q", g = V(0.8, 0.34, 0.34), farbe = o.gelenk, mat = mat })
		w.setze("Armschiene" .. q, { form = "q", g = o.arm, cf = Fo.unterarm(s, 0.4) * CF(0, 0.04, 0) })
		w.setze("Faust" .. q, { form = "q", g = V(o.faust, o.faust, o.faust), farbe = pfote, mat = mat })
		w.setze("Oberschenkel" .. q, { form = "q", g = V(0.66, o.schenkel.X * 0.84, o.schenkel.Z), farbe = o.gelenk, mat = mat })
		w.setze("Schienbein" .. q, { form = "q", g = V(0.58, o.schiene.X * 0.78, o.schiene.Z), farbe = o.gelenk, mat = mat })
		w.setze("Stiefel" .. q, { form = "q", g = o.fuss, farbe = pfote, mat = mat })
		local vorn = -o.schenkel.Z / 2 - 0.02
		w.setze("Schenkel" .. q, if o.raute then { form = "q", g = V(o.schenkel.X * 0.8, o.schenkel.X * 0.8, 0.16), cf = CF(0.41 * s, -1.02, vorn) * W(0.2, -0.2 * s, 0) * Fo.RAUTE }
			else { form = "q", g = V(o.schenkel.X, o.schenkel.Y, 0.18), cf = CF(0.4 * s, -1.02, vorn) * W(0.1, -0.12 * s, 0) })
		w.setze("Schiene" .. q, { form = "w", g = V(o.schiene.X, o.schiene.Y, 0.3), cf = CF(0.37 * s, -1.68, -o.schiene.Z / 2) * W(0, 0, PI) })
	end
end

-- ---------- Reihen und Kränze ----------
-- n Teile im Bogen um eine Mitte (Achse y): Zacken, Blütenblätter, Rocksaum, Kragen. von/bis = Winkel (0 = vorn), kipp > 0 = oben nach außen. farbe = nil: Lack
function Fo.kranz(w: Bauer, glied: string, n: number, form: string, g: Vector3, mitte: CFrame, r: number, kipp: number, farbe: any, mat: Enum.Material?, von: number?, bis: number?): { any }
	local l = {}
	local a0, a1 = von or 0, bis or 2 * PI
	for i = 1, n do
		local a = a0 + (i - 0.5) / n * (a1 - a0)
		local cf = mitte * W(0, -a, 0) * CF(0, 0, -r) * W(-kipp, 0, 0)
		local t = if farbe then w.n(glied, form, g, cf, Werk.wert(farbe, i), mat) else w.l(glied, form, g, cf, if i % 2 == 0 then -0.18 else 0)
		if t then table.insert(l, t) end
	end
	return l
end
-- Rohr von a nach b
function Fo.rohr(w: Bauer, glied: string, a: Vector3, b: Vector3, dick: number, farbe: Color3, mat: Enum.Material?): any
	return w.n(glied, "z", V((b - a).Magnitude, dick, dick), CFrame.lookAt((a + b) / 2, b) * Fo.VORN, farbe, mat or M.Metal)
end

-- ---------- Bewegtes ----------
-- Kette aus hängenden Gliedern: Umhang, Schal, Zopf, Schweif. ort = Aufhängung (die Glieder hängen nach −y), g.Y = Länge eines Glieds.
-- krumm = feste Biegung je Glied, schwung = Wellen vor und zurück, seit = Wellen zur Seite, wind = weht nach hinten, wenn die Figur läuft
export type Glied = { form: string, g: Vector3, farbe: Color3, mat: Enum.Material? }
function Fo.kette(w: Bauer, glied: string, ort: CFrame, stuecke: { Glied }, o: { krumm: number?, schwung: number?, seit: number?, wind: number?, tempo: number?, versatz: number? })
	local z: { { any } } = {}
	for _, e in stuecke do
		local t = w.zn(glied, e.form, e.g, e.farbe, e.mat)
		if t then table.insert(z, { t, CF(0, -e.g.Y / 2, 0) }) end
	end
	local krumm, schwung, seit, wind, tempo, ab = o.krumm or 0, o.schwung or 0.08, o.seit or 0, o.wind or 0.03, o.tempo or 2, o.versatz or 0
	w.immer(function(t, v)
		local cf = ort * W(-min(0.6, v * wind), 0, 0)
		for i, e in z do
			local a = t * tempo - i * 0.8 + ab
			cf = cf * W(sin(a) * schwung - krumm, 0, cos(a) * seit) * e[2]
			w.stell(e[1], cf)
			cf = cf * e[2]
		end
	end)
end
-- Schwingen: je Klinge { Form, Länge, Breite, Dicke, Winkel nach oben, Farbe, Material?, Durchsicht? }, die Länge liegt in x. Immer paarweise, die wichtigste zuerst
function Fo.schwingen(w: Bauer, klingen: { { any } }, o: { x: number?, y: number?, z: number?, dy: number?, hinten: number?, tempo: number?, weit: number? })
	local z: { { any } } = {}
	for i, k in klingen do
		for _, s in { -1, 1 } do
			local t = w.zn("brust", k[1], V(k[2], k[3], k[4]), k[6], k[7], k[8])
			if t then table.insert(z, { t, CF((o.x or 0.25) * s, (o.y or 0.6) - (i - 1) * (o.dy or 0.12), (o.z or 0.95) + (i - 1) * 0.05) * W(0, -(o.hinten or 0.4) * s, 0), CF(k[2] / 2 * s, 0, 0), k[5] * s, s, 1 - (i - 1) * 0.12 }) end
		end
	end
	local tempo, weit = o.tempo or 1.8, o.weit or 0.16
	w.immer(function(t, v)
		local schlag = sin(t * (tempo + v * 0.1)) * weit
		for _, e in z do w.stell(e[1], e[2] * W(0, 0, e[4] + schlag * e[5] * e[6]) * e[3]) end
	end)
end
-- Zahnrad: Scheibe und halb so viele Balken wie Zähne; es dreht sich um die Achse z der Lage. Teile: 1 + zaehne / 2 (+ Nabe auf Hoch)
function Fo.zahnrad(w: Bauer, glied: string, cf: CFrame, r: number, dick: number, zaehne: number, farbe: Color3, scheibe: Color3, tempo: number, mat: Enum.Material?)
	w.n(glied, "z", V(dick * 1.15, r * 1.62, r * 1.62), cf * Fo.VORN, scheibe, mat or M.Metal)
	if w.stufe >= 3 then w.n(glied, "z", V(dick * 1.5, r * 0.5, r * 0.5), cf * Fo.VORN, farbe, mat or M.Metal) end
	local z: { any } = {}
	local n = zaehne // 2
	for i = 1, n do table.insert(z, w.zn(glied, "q", V(r * 2.1, r * 0.36, dick), farbe, mat or M.Metal)) end
	w.immer(function(t)
		for i, x in z do w.stell(x, cf * W(0, 0, t * tempo + i * PI / n)) end
	end)
end
-- Leuchten einzelner Teile zwischen zwei Farben; Grundteile nennt man beim Namen. Im Team bleiben Augen, Brustlicht und die übrigen Lichter in der Teamfarbe.
function Fo.glimmen(w: Bauer, teile: { any }, namen: { string }, a: Color3, b: Color3, tempo: number, versatz: number?)
	local l = table.clone(teile)
	if not w.team then
		for _, n in namen do
			w.setze(n, { farbe = a })
			for _, p in w.figur:GetChildren() do if p.Name == n then table.insert(l, p) end end
		end
	end
	Werk.pulsen(w, l, a, b, tempo, versatz or 0)
end

return Fo
