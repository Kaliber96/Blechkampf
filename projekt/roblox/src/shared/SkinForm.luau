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
