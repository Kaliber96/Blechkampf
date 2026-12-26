--!strict
-- Abschuss-Effekte: Wie fliegen die Stückchen? Reine Rechnung ohne Teile, darum gilt dieselbe Bahn in der Welt (client/Abgang.luau) und auf den
-- Bildern im Menü (client/Kaufbild.luau). Welche Effekte es gibt, steht in Zier.EFFEKTE (erspielt) und Kaufteile.luau (Laden); „art“ dort zeigt hierher.
-- Regeln, die tests/abgang.test.luau nachmisst: höchstens 2,6 s, nichts flackert, dahinter bleibt jeder Gegner zu sehen, nichts fliegt weiter als 6,5 Studs.
-- Maße in Studs um die Mitte des Roboters; „boden“ = so tief liegt der Boden darunter (negativ).
local B = {}
B.DAUER = 2.6
B.WEIT = 6.5
local V, W = Vector3.new, CFrame.Angles
local sin, cos, exp, max, min, clamp, floor, PI = math.sin, math.cos, math.exp, math.max, math.min, math.clamp, math.floor, math.pi

-- form: Q Quader, K Kugel, Z Walze; stoff, durch, spiegel: Aussehen der Stückchen; zahl: wie viele auf Niedrig, Mittel, Hoch
-- wrack: was mit den Teilen des Roboters geschieht: „glut“ verglühen langsam, „eis“ gefrieren, „weg“ gehen in den Stückchen auf
-- fall: Schwere; luft: Luftwiderstand (0 = keiner); sinkt: Tempo, mit dem es zuletzt fällt (kleiner als 0: Es steigt)
export type Art = {
	form: string, stoff: Enum.Material, durch: number, spiegel: number, zahl: { number }, wrack: string, ton: string,
	schwer: number, luft: number, sinkt: number, schub: { number }, hoch: { number }, federt: number,
}
local M = Enum.Material
B.ARTEN = {
	glut = { form = "Q", stoff = M.Neon, durch = 0, spiegel = 0, zahl = { 9, 14, 20 }, wrack = "glut", ton = "ab_glut", schwer = 0, luft = 1.9, sinkt = -1.7, schub = { 1.4, 5 }, hoch = { -0.4, 4.2 }, federt = 0 },
	konfetti = { form = "Q", stoff = M.SmoothPlastic, durch = 0, spiegel = 0, zahl = { 13, 20, 27 }, wrack = "weg", ton = "ab_konfetti", schwer = 0, luft = 3.2, sinkt = 4, schub = { 4, 12.5 }, hoch = { 2, 13 }, federt = 0 },
	blasen = { form = "K", stoff = M.SmoothPlastic, durch = 0.42, spiegel = 0.18, zahl = { 6, 10, 15 }, wrack = "weg", ton = "ab_blasen", schwer = 0, luft = 2.2, sinkt = -1.3, schub = { 1, 5.5 }, hoch = { -1, 4 }, federt = 0 },
	gold = { form = "Z", stoff = M.Metal, durch = 0, spiegel = 0.22, zahl = { 7, 12, 18 }, wrack = "weg", ton = "ab_gold", schwer = 55, luft = 0, sinkt = 0, schub = { 1.2, 4.6 }, hoch = { 7, 19 }, federt = 0.42 },
	frost = { form = "Q", stoff = M.Ice, durch = 0.15, spiegel = 0.1, zahl = { 7, 13, 20 }, wrack = "eis", ton = "ab_frost", schwer = 42, luft = 0, sinkt = 0, schub = { 1, 5 }, hoch = { 3, 12 }, federt = 0.12 },
} :: { [string]: Art }

export type Stueck = {
	a: Art, art: string, g: Vector3, f: Color3, ab: Vector3, v: Vector3, dreh: Vector3, ph: number, lebt: number,
	boden: number, auf: number, vAuf: number, -- wann und wie schnell es am Boden ankommt (auf = 1e9: nie)
}

-- Ort ohne Boden
local function frei(s: Stueck, t: number): Vector3
	local a = s.a
	if a.luft > 0 then
		local k = (1 - exp(-a.luft * t)) / a.luft
		local w = min(1, t * 1.5) * (if s.art == "konfetti" then 0.28 else 0.16)
		return s.ab + V(s.v.X * k + w * sin(t * 4.1 + s.ph), (s.v.Y + a.sinkt) * k - a.sinkt * t, s.v.Z * k + w * cos(t * 3.4 + s.ph * 1.7))
	end
	return s.ab + V(s.v.X * t, s.v.Y * t - a.schwer * t * t / 2, s.v.Z * t)
end

-- nr = das wievielte Stück; r() = Zufall 0 … 1
function B.neu(art: string, nr: number, farben: { Color3 }, boden: number, r: () -> number): Stueck
	local a = B.ARTEN[art]
	local w, tief = r() * 2 * PI, r()
	local schub = a.schub[1] + (a.schub[2] - a.schub[1]) * math.sqrt(r())
	local s: Stueck = {
		a = a, art = art, g = V(1, 1, 1), f = farben[(nr - 1) % #farben + 1],
		ab = V(cos(w) * 0.8 * tief, -1.5 + 3.1 * r(), sin(w) * 0.6 * tief), v = V(cos(w) * schub, a.hoch[1] + (a.hoch[2] - a.hoch[1]) * r(), sin(w) * schub),
		dreh = V((r() - 0.5) * 16, (r() - 0.5) * 9, (r() - 0.5) * 16), ph = r() * 2 * PI, lebt = B.DAUER - 0.5 * r(), boden = boden, auf = 1e9, vAuf = 0,
	}
	if art == "konfetti" then
		s.g = if nr % 4 == 0 then V(0.9, 0.03, 0.12) else V(0.32 + 0.14 * r(), 0.03, 0.26 + 0.08 * r()) -- jedes vierte ein Streifen Luftschlange
	elseif art == "glut" then
		s.f = farben[(nr // 2) % math.min(2, #farben) + 1] -- nur die zwei hellen Farben; die dunkle ist für das Verlöschen der Wrackteile
		-- jedes dritte ein großer Glutbrocken, der länger hält; dazwischen schmale Splitter, die gleich verlöschen
		if nr % 3 == 1 then
			local g = 0.3 + 0.14 * r()
			s.g, s.lebt = V(g, g * 0.8, g), 1.3 + 0.8 * r()
		else
			s.g, s.lebt = V(0.13, 0.3 + 0.2 * r(), 0.13), 0.7 + 0.7 * r()
		end
	elseif art == "blasen" then
		local g = 0.4 + 0.55 * r() * r()
		s.g, s.lebt = V(g, g, g), 0.8 + 1.6 * (nr * 0.618 % 1)
	elseif art == "gold" then
		-- abwechselnd flache Scheiben und schlanke Bolzen (Achse der Walze = x)
		s.g = if nr % 3 == 0 then V(0.52, 0.15, 0.15) else V(0.13, 0.4, 0.4)
	else
		local l = 0.26 + 0.5 * r()
		s.g = V(0.13 + 0.13 * r(), l, 0.09 + 0.09 * r())
	end
	if a.sinkt >= 0 then
		-- Ankunft am Boden: einmal beim Entstehen gesucht, danach wird nur noch eingesetzt
		local halb = min(s.g.X, s.g.Y, s.g.Z) / 2 + 0.01
		local t = 0
		while t < B.DAUER do
			t += 0.02
			if t > 0.1 and frei(s, t).Y <= boden + halb then
				-- den letzten Schritt halbieren, sonst steckte ein schnelles Stück im Boden
				local vor, nach = t - 0.02, t
				for _ = 1, 8 do
					local m = (vor + nach) / 2
					if frei(s, m).Y <= boden + halb then nach = m else vor = m end
				end
				s.auf, s.vAuf = vor, max(0, a.schwer * vor - s.v.Y)
				break
			end
		end
	end
	return s
end

-- liegt flach: dünnste Seite nach oben
local function flach(s: Stueck): CFrame
	local d = W(0, s.ph, 0)
	if s.a.form == "Z" then return if s.g.X > s.g.Y then d else d * W(0, 0, PI / 2) end
	return if s.g.Y <= s.g.Z then d else d * W(PI / 2, 0, 0)
end
-- Lage und Größe (0 = weg, 1 = voll) nach t Sekunden
function B.lage(s: Stueck, t: number): (CFrame, number)
	if t >= s.lebt or t < 0 then return CFrame.new(s.ab), 0 end
	local p: Vector3
	local dreh: CFrame
	local halb = min(s.g.X, s.g.Y, s.g.Z) / 2 + 0.01
	if t <= s.auf then
		p = frei(s, t)
		dreh = W(s.ph + s.dreh.X * t, s.ph * 2 + s.dreh.Y * t, s.dreh.Z * t)
	else
		local o = frei(s, s.auf)
		local u = t - s.auf
		local x, y = 0, 0
		if s.a.federt > 0 then
			-- ein kleiner Hüpfer, dabei rutscht es noch ein Stück
			local hv = s.vAuf * s.a.federt
			local bis = 2 * hv / s.a.schwer
			if u < bis then y = hv * u - s.a.schwer * u * u / 2 end
			x = 0.4 * min(u, bis)
		end
		p = V(o.X + s.v.X * x, s.boden + halb + y, o.Z + s.v.Z * x)
		dreh = if y > 0.02 then W(s.ph + s.dreh.X * t, s.ph * 2, s.dreh.Z * t) else flach(s)
	end
	local gross
	if s.art == "blasen" then
		-- wächst aus dem Nichts, kurz vor dem Platzen wird sie etwas größer
		gross = min(1, 0.25 + t * 3) * (if s.lebt - t < 0.09 then 1.25 else 1)
	elseif s.art == "glut" then
		gross = 1 - (t / s.lebt) ^ 3
	else
		gross = clamp((s.lebt - t) / 0.35, 0, 1)
	end
	return CFrame.new(p) * dreh, gross
end
-- In Stufen statt in jedem Bild ein wenig: Die Größe eines Teils zu ändern ist teuer
function B.stufe(gross: number): number
	return if gross <= 0 then 0 elseif gross > 1 then 1.25 else max(0.25, floor(gross * 4 + 0.999) / 4)
end

-- Farbe eines Wrackteils nach t Sekunden. Es wird einmal weich hell und danach nur noch dunkler: kein Aufblitzen
function B.glut(f: { Color3 }, grund: Color3, t: number): Color3
	if t < 0.3 then return grund:Lerp(f[1], t / 0.3) end
	local k = clamp((t - 0.3) / 1.9, 0, 1)
	return if k < 0.5 then f[1]:Lerp(f[2], k * 2) else f[2]:Lerp(f[3], k * 2 - 1)
end

return B
