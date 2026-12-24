--!strict
-- Kleine Zeichnungen für die Anzeige im Match (Hud.luau): alle elf Waffen von der Seite, der Kopf des eigenen Roboters, der durchschossene Kopf
-- für Kopftreffer und das Rangabzeichen am XP-Balken. Nur Rahmen, keine Bilddateien. Nach dem Aufbau kostet ein Bild nichts.
-- Die Waffen sind nach den echten Modellen gezeichnet (shared/WaffenBau.luau): Maße in deren Einheiten, vorn ist links.
local Glas = require(script.Parent.Glas)

local B = {}
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local rgb = Color3.fromRGB

local function flaeche(eltern: Instance, name: string, x: number, y: number, b: number, h: number, dreh: number, farbe: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position, f.Size = UDim2.fromScale(x, y), UDim2.fromScale(b, h)
	f.Rotation = dreh
	f.BackgroundColor3 = farbe
	f.BorderSizePixel = 0
	f.ZIndex = z
	f.Parent = eltern
	return f
end
local function ecke(f: Instance, anteil: number)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(anteil, 0)
	c.Parent = f
end
local function halter(eltern: Instance, name: string, z: number): Frame
	local k = Instance.new("Frame")
	k.Name = name
	k.BackgroundTransparency = 1
	k.AnchorPoint = Vector2.new(0.5, 0.5)
	k.Position = UDim2.fromScale(0.5, 0.5)
	k.ZIndex = z
	k.Parent = eltern
	return k
end

-- ---------- Waffen ----------
-- Heller als die Modelle: Sie stehen auf dunklem Glas
local HELL, STAHL, GRAU, TIEF, LICHT = rgb(236, 241, 250), rgb(190, 199, 216), rgb(142, 152, 174), rgb(98, 107, 130), Glas.AKZENT
local HOLZ, HOLZ2, TUERKIS, SAND, BLAU, GRUEN = rgb(214, 134, 72), rgb(206, 92, 52), rgb(64, 178, 192), rgb(224, 194, 138), rgb(92, 146, 220), rgb(140, 160, 92)
-- x, y, Länge, Höhe, Drehung, Farbe – das Größte zuerst. Die Abschuss-Liste zeichnet nur die ersten KLEIN Teile
type Teil = { any }
type Waffe = { x: number, y: number, b: number, h: number, teile: { Teil } }
local KLEIN = 8
B.KLEIN = KLEIN
local FORM: { [string]: { Teil } } = {
	blaster = { { -0.36, -0.47, 1.26, 0.36, 0, HELL }, { 0.09, 0.03, 0.66, 0.28, 76, TIEF }, { -0.56, -0.08, 0.46, 0.27, -83, GRAU }, { -1.34, -0.52, 0.66, 0.14, 0, STAHL }, { -1.32, -0.52, 0.32, 0.2, 0, LICHT }, { 0.3, -0.52, 0.14, 0.34, 0, GRAU }, { -1.68, -0.52, 0.12, 0.26, 0, rgb(255, 140, 60) }, { -0.36, -0.36, 0.9, 0.05, 0, GRAU }, { -0.3, -0.7, 0.5, 0.08, 0, TIEF } },
	pistol = { { -0.31, -0.5, 1.02, 0.22, 0, STAHL }, { 0.07, 0.03, 0.72, 0.3, 76, GRAU }, { -0.3, -0.32, 0.86, 0.16, 0, TIEF }, { 0.09, 0.05, 0.5, 0.14, 76, TIEF }, { 0.05, -0.5, 0.2, 0.22, 0, GRAU }, { -0.18, -0.14, 0.2, 0.05, 0, STAHL }, { -0.52, -0.31, 0.32, 0.05, 0, LICHT }, { -0.76, -0.64, 0.07, 0.07, 0, HELL }, { 0.15, 0.38, 0.32, 0.07, -14, HELL } },
	smg = { { -0.2, -0.46, 1.04, 0.28, 0, GRAU }, { 0.09, 0.03, 0.66, 0.26, 76, TIEF }, { -1.02, -0.49, 0.62, 0.27, 0, TUERKIS }, { -0.52, -0.1, 0.36, 0.25, -85, STAHL }, { -0.57, 0.17, 0.32, 0.25, -76, STAHL }, { 0.94, -0.4, 0.1, 0.56, 0, STAHL }, { -1.48, -0.55, 0.34, 0.12, 0, HELL }, { 0.58, -0.56, 0.66, 0.09, 0, STAHL }, { -1.02, -0.6, 0.44, 0.05, 0, LICHT }, { -0.16, -0.65, 0.4, 0.09, 0, TIEF } },
	shotgun = { { -1.68, -0.63, 1.95, 0.17, 0, GRAU }, { -0.24, -0.5, 1, 0.37, 0, STAHL }, { 0.88, -0.29, 0.74, 0.39, 7, HOLZ }, { -1.2, -0.43, 0.68, 0.29, 0, HOLZ }, { 0.07, 0, 0.6, 0.26, 76, HOLZ }, { 0.4, -0.42, 0.42, 0.24, 11, HOLZ }, { -2.02, -0.46, 0.5, 0.13, 0, TIEF }, { 1.27, -0.23, 0.09, 0.42, 7, LICHT }, { -0.24, -0.6, 0.6, 0.06, 0, HELL }, { -1.2, -0.43, 0.5, 0.05, 0, HOLZ2 } },
	ak = { { -0.36, -0.46, 1.32, 0.32, 0, GRAU }, { 0.9, -0.32, 0.78, 0.36, 6, HOLZ }, { -0.22, -0.63, 1.02, 0.23, 0, STAHL }, { -1.36, -0.47, 0.74, 0.24, 0, HOLZ }, { -2.2, -0.55, 1.25, 0.13, 0, STAHL }, { -0.62, -0.14, 0.33, 0.38, 7, HOLZ2 }, { -0.71, 0.13, 0.33, 0.34, 22, HOLZ2 }, { 0.09, 0.02, 0.62, 0.26, 76, HOLZ2 }, { 0.42, -0.42, 0.36, 0.24, 8, HOLZ }, { -2.66, -0.68, 0.07, 0.2, 0, STAHL }, { -0.62, -0.42, 0.4, 0.05, 0, LICHT } },
	m4 = { { -0.32, -0.6, 1.24, 0.22, 0, GRAU }, { -1.42, -0.58, 1.02, 0.24, 0, SAND }, { -0.24, -0.41, 0.94, 0.2, 0, TIEF }, { 0.86, -0.46, 0.54, 0.34, 0, SAND }, { -0.61, -0.1, 0.42, 0.31, -87, STAHL }, { -0.68, 0.23, 0.36, 0.31, -76, STAHL }, { 0.09, 0.03, 0.62, 0.25, 76, GRAU }, { 0.48, -0.55, 0.5, 0.15, 0, STAHL }, { -2.2, -0.58, 0.62, 0.12, 0, STAHL }, { -0.3, -0.78, 0.7, 0.08, 0, TIEF }, { -1.4, -0.5, 0.6, 0.05, 0, LICHT } },
	deagle = { { -0.23, -0.55, 0.88, 0.3, 0, STAHL }, { -0.96, -0.55, 0.64, 0.24, 0, HELL }, { 0.07, 0.03, 0.72, 0.32, 76, HOLZ }, { -0.36, -0.33, 1.06, 0.17, 0, GRAU }, { 0.06, 0.02, 0.44, 0.14, 76, HOLZ2 }, { 0.08, -0.55, 0.16, 0.3, 0, GRAU }, { -0.2, -0.12, 0.24, 0.06, 0, STAHL }, { -0.68, -0.33, 0.36, 0.05, 0, LICHT }, { 0.16, 0.39, 0.34, 0.08, -14, HELL } },
	sniper = { { -2.2, -0.58, 2.3, 0.15, 0, STAHL }, { -0.5, -0.36, 1.6, 0.24, 0, BLAU }, { -0.42, -0.57, 1.3, 0.22, 0, GRAU }, { -0.5, -0.89, 1.15, 0.2, 0, HELL }, { -1.72, -0.41, 0.96, 0.21, 0, BLAU }, { 0.09, 0.02, 0.62, 0.26, 76, TIEF }, { 1.18, -0.26, 0.24, 0.56, 0, BLAU }, { 0.72, -0.45, 0.82, 0.14, 0, BLAU }, { -0.68, -0.13, 0.42, 0.3, 0, TIEF }, { -3.46, -0.58, 0.34, 0.22, 0, GRAU }, { -1.12, -0.89, 0.12, 0.28, 0, LICHT }, { -0.5, -0.73, 0.46, 0.16, 0, TIEF } },
	lmg = { { -0.46, -0.44, 1.6, 0.36, 0, GRAU }, { -0.66, 0, 0.62, 0.52, 0, GRUEN }, { 0.9, -0.38, 0.68, 0.42, 0, GRUEN }, { -1.72, -0.5, 1, 0.28, 0, STAHL }, { -2.62, -0.5, 0.86, 0.13, 0, HELL }, { 0.09, 0.02, 0.64, 0.26, 76, TIEF }, { -0.62, -0.69, 0.88, 0.14, 0, GRUEN }, { 0.46, -0.44, 0.3, 0.22, 0, TIEF }, { -1.72, -0.5, 0.8, 0.07, 0, TIEF }, { -2.96, -0.5, 0.16, 0.22, 0, GRAU }, { -0.86, -0.5, 0.5, 0.05, 0, LICHT } },
	rpg = { { -0.2, -0.62, 2.7, 0.38, 0, GRUEN }, { 0.12, -0.62, 0.76, 0.48, 0, HOLZ }, { -2.12, -0.62, 0.42, 0.52, 0, rgb(120, 178, 100) }, { -2.42, -0.62, 0.3, 0.3, 45, rgb(120, 178, 100) }, { 0.09, -0.06, 0.6, 0.26, 76, HOLZ }, { 1.24, -0.62, 0.18, 0.64, 0, STAHL }, { -1.72, -0.62, 0.42, 0.2, 0, STAHL }, { -2.1, -0.62, 0.09, 0.54, 0, LICHT }, { -1.5, -0.62, 0.1, 0.48, 0, STAHL }, { -0.62, -0.74, 1.3, 0.06, 0, rgb(190, 208, 140) } },
	jagd = { { -2.1, -0.55, 2.3, 0.13, 0, STAHL }, { -0.55, -0.37, 1.5, 0.23, 0, HOLZ }, { 0.86, -0.2, 0.88, 0.37, 7, HOLZ }, { -0.42, -0.55, 1.2, 0.18, 0, GRAU }, { -1.75, -0.4, 1, 0.2, 0, HOLZ }, { 0.2, -0.19, 0.52, 0.32, 32, HOLZ }, { -0.42, -0.81, 1.05, 0.17, 0, HELL }, { 1.27, -0.15, 0.08, 0.38, 7, TIEF }, { -0.02, -0.1, 0.24, 0.05, 0, STAHL }, { -0.8, -0.67, 0.1, 0.14, 0, GRAU }, { -0.1, -0.67, 0.1, 0.14, 0, GRAU } },
}
local WAFFEN: { [string]: Waffe } = {}
local MEISTE = 0
local function grenzen(teile: { Teil }): { number }
	local g = { 99, -99, 99, -99 }
	for _, t: any in teile :: { any } do
		local w = math.rad(t[5])
		local c, s = math.abs(math.cos(w)), math.abs(math.sin(w))
		local bx, by = (c * t[3] + s * t[4]) / 2, (s * t[3] + c * t[4]) / 2
		g[1], g[2], g[3], g[4] = math.min(g[1], t[1] - bx), math.max(g[2], t[1] + bx), math.min(g[3], t[2] - by), math.max(g[4], t[2] + by)
	end
	return g
end
for art, teile in FORM do
	local g = grenzen(teile)
	WAFFEN[art] = { x = (g[1] + g[2]) / 2, y = (g[3] + g[4]) / 2, b = g[2] - g[1], h = g[4] - g[3], teile = teile }
	MEISTE = math.max(MEISTE, #teile)
end
B.WAFFEN = WAFFEN

export type Bild = { k: Frame, teile: { Frame }, art: string, masse: string }
-- Leeres Waffenbild aus einem festen Vorrat von Rahmen; anzahl = höchstens so viele Teile
function B.waffeNeu(eltern: Instance, z: number, anzahl: number?): Bild
	local k = halter(eltern, "Waffe", z)
	local l = {}
	for i = 1, math.min(anzahl or MEISTE, MEISTE) do
		l[i] = flaeche(k, "Teil", 0, 0, 0, 0, 0, WEISS, z)
		l[i].Visible = false
	end
	return { k = k, teile = l, art = "", masse = "" }
end
-- Zeichnet eine Waffe in einen Kasten von breit × hoch Bildpunkten; spiegeln = der Lauf zeigt nach rechts, unten = flache Waffen
-- liegen am unteren Rand des Kastens. Setzt nur, wenn sich etwas ändert
function B.waffeZeigen(bild: Bild, art: string, breit: number, hoch: number, spiegeln: boolean?, unten: boolean?)
	local masse = breit .. "x" .. hoch
	if bild.art == art and bild.masse == masse then return end
	bild.art, bild.masse = art, masse
	local w = WAFFEN[art]
	bild.k.Size = UDim2.fromOffset(breit, hoch)
	bild.k.Visible = w ~= nil
	if not w then return end
	-- lange Waffen füllen die Breite, kurze die Höhe; flache dürfen eine Spur höher werden, sonst sind sie nur ein Strich
	local kx = math.min(breit / w.b, hoch / w.h)
	local ky = math.min(hoch / w.h, kx * 1.25)
	local seite = if spiegeln then -1 else 1
	local tiefer = if unten then (hoch - w.h * ky) / 2 else 0
	for i, f in bild.teile do
		local t = w.teile[i]
		f.Visible = t ~= nil
		if t then
			local flach = math.abs(t[5]) < 45
			f.Position = UDim2.new(0.5, (t[1] - w.x) * kx * seite, 0.5, (t[2] - w.y) * ky + tiefer)
			f.Size = UDim2.fromOffset(math.max(1, t[3] * (if flach then kx else ky)), math.max(1, t[4] * (if flach then ky else kx)))
			f.Rotation = t[5] * seite
			f.BackgroundColor3 = t[6]
		end
	end
end

-- So breit wird das Bild in einem Kasten von breit × hoch wirklich (eine Pistole braucht weniger Platz als ein Gewehr)
function B.waffeBreit(art: string, breit: number, hoch: number): number
	local w = WAFFEN[art]
	return if w then math.ceil(math.min(breit, hoch * w.b / w.h)) else breit
end

-- ---------- Der eigene Roboter neben dem Lebensbalken ----------
-- Blechkopf in der Farbe des eigenen Roboters mit dunklem Sehschlitz und glühenden Augen. Er nimmt sichtbar Schaden (Glas.stufe): 0 heil, 1 Risse in der
-- Stirn, 2 ein Auge aus und die Wange aufgerissen, 3 beide Augen aus. Rolle: h Hülle, k Kiefer, s Stahl, d dunkel (Name „Loch“), g Glut, l Glanz, m Helm
local GLUT, HELM, HELM_TIEF = rgb(255, 84, 66), rgb(112, 124, 98), rgb(66, 74, 60)
local DUNKEL = rgb(14, 17, 27)
type Kopf = { k: Frame, huelle: { Frame }, kiefer: { Frame }, helm: { Frame } }
local KOPF: { { [any]: any } } = {
	{ "s", 0.5, 0.12, 0.07, 0.2 }, { "g", 0.5, 0.05, 0.17, 0.17, 0, 0.5, bis = 2 }, { "s", 0.05, 0.57, 0.14, 0.34, 0, 0.4 }, { "s", 0.95, 0.57, 0.14, 0.34, 0, 0.4 },
	{ "h", 0.5, 0.58, 0.84, 0.76, 0, 0.26, glanz = true }, { "k", 0.5, 0.86, 0.56, 0.22, 0, 0.3 }, { "d", 0.5, 0.53, 0.74, 0.29, 0, 0.35 },
	{ "g", 0.32, 0.54, 0.22, 0.13, 14, 0.3, bis = 2 }, { "g", 0.68, 0.54, 0.22, 0.13, -14, 0.3, bis = 1 }, { "h", 0.31, 0.41, 0.36, 0.1, 15 }, { "h", 0.69, 0.41, 0.36, 0.1, -15 },
	{ "d", 0.5, 0.86, 0.42, 0.11, 0, 0.3 }, { "k", 0.43, 0.86, 0.04, 0.12 }, { "k", 0.57, 0.86, 0.04, 0.12 }, { "l", 0.36, 0.27, 0.3, 0.06, 0, 0.5 },
	{ "d", 0.62, 0.25, 0.05, 0.15, 28, ab = 1 }, { "d", 0.62, 0.35, 0.05, 0.13, -34, ab = 1 }, { "d", 0.17, 0.78, 0.2, 0.055, -30, ab = 2 }, { "d", 0.25, 0.71, 0.13, 0.055, 40, ab = 2 }, { "s", 0.68, 0.54, 0.2, 0.05, -14, ab = 2 },
	{ "d", 0.34, 0.33, 0.055, 0.2, -26, ab = 3 }, { "d", 0.76, 0.72, 0.055, 0.2, 30, ab = 3 }, { "s", 0.32, 0.54, 0.2, 0.05, 14, ab = 3 },
	{ "m", 0.5, 0.24, 0.94, 0.36, 0, 0.5, unten = 0.1 }, { "m", 0.5, 0.39, 1.04, 0.09, 0, 0.5, tief = true }, { "m", 0.5, 0.24, 0.1, 0.32, 0, 0.3, tief = true },
}
function B.kopf(eltern: Instance, z: number): Kopf
	local k = halter(eltern, "Symbol", z)
	k:SetAttribute("Art", "kopf")
	local kopf: Kopf = { k = k, huelle = {}, kiefer = {}, helm = {} }
	for _, t in KOPF do
		local r = t[1]
		local farbe = if r == "d" then DUNKEL elseif r == "g" then GLUT elseif r == "l" then WEISS elseif r == "m" then (if t.tief then HELM_TIEF else HELM) else STAHL
		local f = flaeche(k, if r == "d" then "Loch" else "Blech", t[2], t[3], t[4], t[5], t[6] or 0, farbe, z)
		if t[7] then
			ecke(f, t[7])
			if t.unten then
				pcall(function()
					local c: any = f:FindFirstChildOfClass("UICorner")
					local u: any = t.unten
					c.BottomLeftRadius, c.BottomRightRadius = UDim.new(u, 0), UDim.new(u, 0)
				end)
			end
		end
		if r == "l" then f.BackgroundTransparency = 0.35 end
		if t.glanz then
			local g = Instance.new("UIGradient")
			g.Rotation = 80
			g.Color = ColorSequence.new(WEISS, rgb(128, 128, 146))
			g.Parent = f
		end
		if r == "h" then table.insert(kopf.huelle, f) elseif r == "k" then table.insert(kopf.kiefer, f) end
		if r == "m" then
			table.insert(kopf.helm, f)
			f.Visible = false
		elseif t.ab or t.bis then
			f:SetAttribute("Ab", t.ab or 0)
			f:SetAttribute("Bis", t.bis or 9)
			f.Visible = t.ab == nil
		end
	end
	return kopf
end
function B.kopfFarbe(kopf: Kopf, farbe: Color3)
	for i, f in kopf.huelle do f.BackgroundColor3 = if i == 1 then farbe else farbe:Lerp(SCHWARZ, 0.38) end -- die Brauen dunkler
	for _, f in kopf.kiefer do f.BackgroundColor3 = farbe:Lerp(WEISS, 0.42) end
end
function B.kopfHelm(kopf: Kopf, an: boolean)
	for _, f in kopf.helm do f.Visible = an end
end

-- ---------- Kopftreffer ----------
-- Blechschädel mit Einschuss in der Stirn und Rissen: auch ohne Farbe von einem gewöhnlichen Abschuss zu unterscheiden
function B.kopftreffer(eltern: Instance, z: number, seite: number): Frame
	local k = halter(eltern, "Kopftreffer", z)
	k.Size = UDim2.fromOffset(seite, seite)
	local kopf = flaeche(k, "Blech", 0.5, 0.46, 0.92, 0.76, 0, rgb(255, 214, 200), z)
	ecke(kopf, 0.36)
	flaeche(k, "Blech", 0.5, 0.84, 0.54, 0.3, 0, rgb(255, 214, 200), z)
	flaeche(k, "Loch", 0.27, 0.62, 0.24, 0.15, 18, DUNKEL, z)
	flaeche(k, "Loch", 0.73, 0.62, 0.24, 0.15, -18, DUNKEL, z)
	flaeche(k, "Loch", 0.5, 0.92, 0.07, 0.2, 0, DUNKEL, z)
	flaeche(k, "Loch", 0.36, 0.25, 0.4, 0.08, 24, DUNKEL, z)
	flaeche(k, "Loch", 0.8, 0.4, 0.3, 0.08, 62, DUNKEL, z)
	ecke(flaeche(k, "Loch", 0.62, 0.24, 0.4, 0.4, 0, LICHT, z), 0.5)
	ecke(flaeche(k, "Loch", 0.62, 0.24, 0.18, 0.18, 0, DUNKEL, z), 0.5)
	return k
end

-- ---------- Rangabzeichen am XP-Balken ----------
-- Blechplatte mit zwei Klingen an jeder Seite in der Farbe des Rangs. voll = eigenes Level, sonst das nächste (dunkle Platte, farbiger Rand)
export type Abzeichen = { k: Frame, farbig: { Frame }, platte: Frame, rand: UIStroke, voll: boolean }
function B.abzeichen(eltern: Instance, z: number, voll: boolean): Abzeichen
	local k = halter(eltern, "Abzeichen", z)
	k.Size = UDim2.fromOffset(40, 24)
	local farbig = {}
	for _, s in { -1, 1 } do
		for i, q in { { 0.44, 0.34, 0.24, 0.2, 24 }, { 0.42, 0.62, 0.2, 0.17, 24 } } do
			local f = flaeche(k, "Klinge", 0.5 + q[1] * s, q[2], q[3], q[4], q[5] * s, STAHL, z)
			f.BackgroundTransparency = if voll then (i - 1) * 0.25 else 0.45
			table.insert(farbig, f)
		end
	end
	local platte = flaeche(k, "Platte", 0.5, 0.5, 0.74, 0.92, 0, STAHL, z)
	ecke(platte, 0.3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WEISS), ColorSequenceKeypoint.new(0.48, rgb(205, 205, 215)), ColorSequenceKeypoint.new(0.52, rgb(160, 160, 176)), ColorSequenceKeypoint.new(1, rgb(112, 112, 130)) })
	g.Parent = platte
	local rand = Instance.new("UIStroke")
	rand.Thickness = 1.5
	rand.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	rand.Parent = platte
	return { k = k, farbig = farbig, platte = platte, rand = rand, voll = voll }
end
function B.abzeichenFarbe(a: Abzeichen, farbe: Color3)
	for _, f in a.farbig do f.BackgroundColor3 = farbe end
	a.platte.BackgroundColor3 = if a.voll then farbe:Lerp(SCHWARZ, 0.22) else rgb(44, 52, 74)
	a.rand.Color = if a.voll then farbe:Lerp(WEISS, 0.6) else farbe
	a.rand.Transparency = if a.voll then 0.1 else 0.35
end

return B
