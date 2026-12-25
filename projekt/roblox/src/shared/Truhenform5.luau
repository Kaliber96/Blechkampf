--!strict
-- Form der MYTHISCHEN Truhe (Stufe 5, Drachentruhe): Sie ist ein Drachenkopf auf Pranken. Der Körper ist der Unterkiefer, der Deckel der Oberkopf mit
-- Schnauze, Augen und Hörnern; geht sie auf, reißt er das Maul auf. Ein eisernes Siegel mit Krallenspuren hält es zu.
-- Maße in Studs: Sie steht auf y = 0, vorn ist +z; zu ist sie etwa 4,6 breit, 4 tief und 3,4 hoch (ohne die Hörner).
-- Eigene bewegliche Teile (der Film stellt sie über lage.eigen): lidL und lidR = Augenlider (hier offen, unter der Braue versteckt),
-- pupilleL und pupilleR, zunge, plattenA und plattenB = kreisende Platten mit Krallenspuren, hornL und hornR (richten sich beim Aufreißen neben dem Maul auf),
-- braueL und braueR = Augenhöhle und Braue (heben sich mit den Augen über den Rand des offenen Mauls),
-- zahnV und zahnS = obere Zähne vorn und seitlich (klappen beim Aufreißen nach unten wie bei einer Schlange),
-- schatz und gaumen = was nur im offenen Maul zu sehen ist (der Film nimmt es weg, sobald er zugeschnappt hat).
-- Farben und Zeiten: Truhen.luau, Eintrag „mythisch“; besondere Filmteile: client/Truhenszene5.luau; Bauteile: Truhenkasten.luau.
local Truhen = require(script.Parent.Truhen)
local Truhenkasten = require(script.Parent.Truhenkasten)

local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local KEIL, HALB, WALZE = Enum.PartType.Wedge, Enum.PartType.CornerWedge, Enum.PartType.Cylinder
local sin, cos, PI = math.sin, math.cos, math.pi
local WEISS, SCHWARZ = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local STEHT, VORN = Truhenkasten.STEHT, Truhenkasten.VORN
local GLATT = M.SmoothPlastic

local SCHARNIER = V(0, 2.02, -1.36)
local SCHLOSS = CF(0, 1.86, 2.3)
-- Auge: Mitte und Haltung (s = -1 links, 1 rechts); die innere Ecke liegt tiefer – das macht den bösen Blick
local function auge(s: number): CFrame return CF(s * 1.3, 2.74, 1.36) * W(-0.12, s * 0.3, s * 0.3) end
local LID_AUF, LID_ZU = CF(0, 0.36, -0.2), CF(0, 0, 0.03)

-- Dreieckige Platte, die eine einspringende Ecke des Mauls schräg füllt (von oben gesehen): x, z = Ecke, breit nach außen, lang nach vorn
local function ecke(b: Truhenkasten.Bau, s: number, x: number, y: number, z: number, breit: number, hoch: number, lang: number, f: Color3, mat: Enum.Material)
	b.t(KEIL, V(hoch, breit, lang), CFrame.fromMatrix(V(s * (x + breit / 2), y, z + lang / 2), V(0, s, 0), V(s, 0, 0), V(0, 0, -1)), f, mat)
end
-- Zahn, Kralle, Stachel: Fuß bei c, Spitze nach +y. teile: 1 = Keil, 2 = halbe Pyramide (Rücken flach, Grat nach +z), 4 = ganze Pyramide
local function dorn(b: Truhenkasten.Bau, c: CFrame, lang: number, breit: number, dick: number, teile: number, toene: { Color3 }, mat: Enum.Material)
	if teile >= 4 then
		b.spitze(breit, lang, dick, c, toene, mat)
	elseif teile == 2 then
		b.t(HALB, V(breit / 2, lang, dick), c * CF(-breit / 4, lang / 2, 0), toene[1], mat)
		b.t(HALB, V(dick, lang, breit / 2), c * W(0, PI / 2, 0) * CF(0, lang / 2, breit / 4), toene[2], mat)
	else
		b.t(KEIL, V(dick, lang, breit), c * CF(0, lang / 2, 0) * W(0, PI / 2, 0), toene[1], mat)
	end
end
-- Gebogenes Horn aus Ringen, die dünner werden; schritt = Drehung von Ring zu Ring
local function horn(b: Truhenkasten.Bau, c: CFrame, n: number, lang: number, r: number, schritt: CFrame, f1: Color3, f2: Color3)
	for i = 0, n - 1 do
		local u = 1 - i / n
		if i == n - 1 then
			dorn(b, c, lang * 1.7, r * 2.6 / n, r * 2.6 / n, if b.fein == 0 then 4 else 2, { f1, f1:Lerp(WEISS, 0.3), f2, f1 }, GLATT)
		else
			b.t(WALZE, V(lang * 1.16, 2 * r * u, 2 * r * u), c * CF(0, lang / 2, 0) * STEHT, if i % 2 == 0 then f1 else f2, GLATT)
		end
		c = c * CF(0, lang, 0) * schritt
	end
end

local function bauen(b: Truhenkasten.Bau, st: Truhen.Stufe, wahl: Truhenkasten.Wahl)
	local fein, innen, vorn = b.fein, wahl.innen == true, wahl.vorn == true
	local C = st.farben
	local L, LH = C.licht, C.hell
	local klein = fein == 0
	-- im Kleinbild kräftigere Haut: Auf dunklem Grund soll man ihn auch 48 Bildpunkte klein sofort erkennen
	local HAUT = if klein then C.holz:Lerp(C.schuppe, 0.25) else C.holz
	local HAUT2 = if klein then C.holz2:Lerp(C.schuppe, 0.4) else C.holz2
	local ROT, ROT2, HORN, HORN2 = C.schuppe, C.schuppe2, C.horn, C.horn2
	local ZAHN = { HORN, HORN:Lerp(WEISS, 0.35), HORN2, HORN }
	local EISEN, EISEN2 = C.stahl, C.stahl2

	-- Pranken: vorn mit drei Krallen, dazu die kräftigen Vorderbeine
	for _, x in { -1, 1 } do
		for _, z in if klein then { 1 } else { -1, 1 } do
			local hinten = z < 0
			local c = CF(x * 1.86, 0.34, if hinten then -1.1 else 1.36) * W(0, x * (if hinten then 0.9 else 0.3), 0)
			b.aussen = hinten -- hinter dem offenen Maul und dem Fund nicht zu sehen
			b.ei(1.0, 0.68, 1.1, c, HAUT2, GLATT)
			b.aussen = false
			if hinten and vorn then continue end
			for k = -1, 1 do
				if hinten and k == 0 then continue end
				local w = c * W(0, k * 0.42, 0) * CF(0, -0.08, 0.5)
				b.aussen = true
				if fein >= 2 and not hinten then b.ei(0.34, 0.38, 0.5, w * CF(0, 0, -0.04), HAUT, GLATT) end
				b.aussen = false
				dorn(b, w * CF(0, 0, if klein then 0 else 0.12) * W(PI / 2 + 0.3, 0, 0), 0.52, 0.22, 0.24, 2, ZAHN, GLATT)
			end
			if not hinten then
				b.q(0.66, 1.15, 0.8, CF(x * 1.86, 0.98, 1.02) * W(-0.3, 0, x * 0.1), HAUT, GLATT)
				if fein >= 2 then
					for i = 0, 1 do b.q(0.5, 0.5, 0.12, CF(x * 1.94, 1.26 - i * 0.36, 1.42 + i * 0.12) * W(-0.3, x * 0.3, PI / 4), if i == 0 then ROT else ROT2, GLATT) end
					b.aussen = true
					dorn(b, CF(x * 2.14, 1.3, 0.75) * W(-0.9, 0, -x * 0.8), 0.55, 0.3, 0.2, 2, ZAHN, GLATT) -- Ellenbogen
					b.aussen = false
				end
			end
		end
	end

	-- Unterkiefer
	if fein >= 2 then b.platte(3.5, 1.1, 2.62, 0.4, CF(0, 1.14, 0), HAUT, GLATT) else b.q(3.4, 1.1, 2.6, CF(0, 1.14, 0), HAUT, GLATT) end
	-- Kinn: ragt unter der Schnauze vor, unten abgeschrägt und mit hellen Bauchplatten belegt
	b.q(2.3, 0.52, 1.0, CF(0, 1.44, 1.62), HAUT2, GLATT)
	b.t(KEIL, V(2.1, 0.6, 0.86), CF(0, 0.9, 1.68) * W(PI, 0, 0), HAUT, GLATT)
	if fein >= 1 then
		for i = 0, if fein >= 2 then 2 else 1 do
			local u = i / (if fein >= 2 then 2 else 1)
			b.q(1.9 - 0.5 * u, 0.46, 0.12, CF(0, 1.2 - 0.56 * u, 2.12 - 0.76 * u) * W(0.5, 0, 0), C.bauch:Lerp(HAUT, 0.12 + 0.16 * i), GLATT)
		end
	end
	-- Lippe: heller Rand um das ganze Maul; darauf die glühende Fuge
	local function rand(y: number, hoch: number, aus: number, dick: number, f: Color3, mat: Enum.Material, glut: number?)
		for _, s in { -1, 1 } do
			b.q(dick, hoch, 2.62 + aus, CF(s * (1.72 + aus / 2 - dick / 2 + 0.05), y, -0.04), f, mat, glut)
			b.q(0.62, hoch, dick, CF(s * 1.42, y, 1.3 + aus / 2 - dick / 2 + 0.02), f, mat, glut)
			b.q(dick, hoch, 1.0, CF(s * (1.15 + aus / 2 - dick / 2 + 0.03), y, 1.64), f, mat, glut)
		end
		b.q(2.3 + aus, hoch, dick, CF(0, y, 2.12 + aus / 2 - dick / 2 + 0.02), f, mat, glut)
		if fein >= 2 then b.q(3.4, hoch, dick, CF(0, y, -1.24), f, mat, glut) end
	end
	if innen then
		rand(1.78, 0.2, 0.1, 0.28, ROT2, GLATT)
		rand(1.91, 0.07, 0, 0.18, L, M.Neon, 1.2)
	else
		b.q(3.54, 0.2, 2.7, CF(0, 1.78, 0), ROT2, GLATT)
		b.q(2.4, 0.2, 1.0, CF(0, 1.78, 1.68), ROT2, GLATT)
		b.q(3.44, 0.09, 2.62, CF(0, 1.91, 0), L, M.Neon)
		b.q(2.32, 0.09, 1.0, CF(0, 1.91, 1.64), L, M.Neon)
	end
	-- Schuppen vorn und an den Seiten: auf die Spitze gestellte Platten, wie Dachziegel übereinander
	if fein >= 1 then
		-- (wenn das Maul aufgeht, verschwinden alle bis auf die äußersten der oberen Reihe hinter dem Licht)
		for r = 0, if fein >= 2 then 2 else 1 do
			for _, s in { -1, 1 } do
				for i = 0, if fein >= 3 then 1 else 0 do
					b.aussen = r < 2 or i == 1
					b.q(0.46, 0.46, 0.1, CF(s * (1.34 - i * 0.38 + (r % 2) * 0.16), 0.84 + r * 0.32, 1.33 - 0.02 * i) * W(-0.16, 0, PI / 4), if (r + i) % 2 == 0 then ROT else ROT2, GLATT)
				end
			end
		end
	end
	b.aussen = true
	if fein >= 2 then
		for _, s in { -1, 1 } do
			for r = 0, 1 do
				for i = -1, 0 do b.q(0.56, 0.56, 0.1, CF(s * 1.77, 1.02 + r * 0.42, i * 0.56 - 0.1 + r * 0.28) * W(0, s * PI / 2, 0) * W(-0.14, 0, PI / 4), if (r + i) % 2 == 0 then ROT else ROT2, GLATT) end
			end
		end
	end
	b.aussen = false
	-- untere Zähne, zwischen den oberen
	local zt = if fein >= 3 then 2 else 1
	for _, s in { -1, 1 } do
		if fein >= 1 then dorn(b, CF(s * 0.72, 1.84, 2.18), 0.36, 0.26, 0.16, zt, ZAHN, GLATT) end
		dorn(b, CF(s * 1.5, 1.84, 1.42) * W(0, 0, -s * 0.08), if klein then 0.6 else 0.46, if klein then 0.36 else 0.28, 0.18, zt, ZAHN, GLATT)
	end
	-- Rücken, anders als vorn: Stachelkamm, Knochengelenke und ein geringelter Schwanz
	if fein >= 1 and not vorn then
		for _, s in { -1, 1 } do
			b.z(0.5, 0.2, CF(SCHARNIER + V(s * 1.1, 0, 0)), HORN2, GLATT)
			if fein >= 2 then b.q(0.34, 0.8, 0.12, CF(s * 1.1, 1.6, -1.34), HORN2, GLATT) end
		end
		horn(b, CF(0, 0.95, -1.25) * W(-PI / 2 - 0.25, 0, 0), if fein >= 2 then 6 else 4, 0.44, 0.46, W(0.16, 0, 0.42), HAUT2, HAUT)
		for i = 0, 1 do dorn(b, CF(0, 1.5 - i * 0.3, -1.34 - i * 0.14) * W(-1.1, 0, 0), 0.4, 0.2, 0.34, 1, { ROT }, GLATT) end
	end

	-- Schatz im Maul: Goldhaufen, Münzen, Steine und ein Drachenei; davor die Zunge
	if innen then
		b.gruppe = "schatz"
		b.q(3.1, 0.06, 2.2, CF(0, 1.62, -0.05), LH, M.Neon, 1.2)
		b.q(2.0, 0.06, 0.8, CF(0, 1.68, 1.55), L, M.Neon, 1.2)
		b.ei(3.0, 0.94, 2.0, CF(0, 1.62, -0.1), C.schatz, M.Metal)
		for i = 0, ({ 2, 4, 4 })[fein] or 3 do
			local w, r = i * 2.4 + 2.2, 0.2 + 0.74 * math.sqrt((i + 0.5) / 16)
			local x, z = cos(w) * r, sin(w) * r
			local y = math.sqrt(math.max(0.05, 1 - x * x * 0.9 - z * z * 0.9))
			b.z(0.07, 0.21, CF(x * 1.42, 1.64 + y * 0.45, z * 0.92 - 0.1) * W(z * 0.75, 0, -x * 0.75) * STEHT, st.gold[i % #st.gold + 1], M.Metal)
		end
		if fein >= 2 then
			b.ei(0.62, 0.86, 0.62, CF(0.86, 2.12, -0.2) * W(0.2, 0, -0.35), ROT, GLATT)
			for i = 0, 1 do b.q(0.24, 0.24, 0.06, CF(0.86, 2.12, -0.2) * W(0.2, i * 0.75 - 0.6, -0.35) * CF(0, 0.02 + 0.12 * (i % 2), 0.29) * W(-0.1, 0, PI / 4), LH, M.Neon, 0.7) end
		end
		b.gruppe = "zunge"
		b.ei(0.92, 0.26, 1.3, CF(0, 1.94, 0.95) * W(0.12, 0, 0), C.zunge, GLATT)
		if fein >= 2 then b.ei(0.74, 0.22, 0.95, CF(0, 1.9, 1.62) * W(0.02, 0, 0), C.zunge:Lerp(WEISS, 0.06), GLATT) end
		for _, s in { -1, 1 } do dorn(b, CF(s * 0.14, 1.88, 1.98) * W(PI / 2 + 0.05, s * 0.0, 0) * W(0, 0, -s * 0.28), 0.5, 0.26, 0.12, 2, { C.zunge, C.zunge }, GLATT) end
		b.gruppe = "k"
	end

	-- Siegel: eine Eisenscheibe mit drei glühenden Krallenspuren hält das Maul zu
	if fein >= 1 then
		b.gruppe = "s"
		local o = SCHLOSS
		b.aussen = true
		if fein >= 2 then b.schild(0.34, 1.02, 0.12, 0.07, o * CF(0, 0, -0.04), EISEN2, M.Metal) end
		b.aussen = false
		for k = 0, if fein >= 2 then 3 else 1 do b.q(0.94, 0.17, 0.14, o * W(0, 0, k * PI / (if fein >= 2 then 4 else 2) + PI / 8), EISEN2, M.Metal) end
		if fein >= 2 then b.z(0.2, 0.4, o * VORN, EISEN2, M.Metal) end
		b.z(0.24, 0.35, o * VORN, L, M.Neon, 1.2)
		b.z(0.28, 0.3, o * VORN, EISEN, M.Metal)
		for k = -1, 1 do b.q(0.065, 0.42 - 0.12 * math.abs(k), 0.3, o * CF(k * 0.13, -k * 0.03, 0) * W(0, 0, -0.32), if k == 0 then LH else L, M.Neon, 1.3) end
		-- zwei Spangen, die seitlich herausschnappen
		for _, s in { -1, 1 } do
			b.gruppe = if s < 0 then "l" else "r"
			b.aussen = true
			b.q(0.6, 0.16, 0.12, CF(s * 0.68, 1.86, 2.26), EISEN2, M.Metal)
			b.aussen = false
		end
	end

	-- Oberkopf
	b.gruppe = "d"
	b.q(3.72, 0.2, 2.8, CF(0, 2.07, 0), ROT2, GLATT) -- Oberlippe
	b.q(2.52, 0.2, 1.0, CF(0, 2.07, 1.72), ROT2, GLATT)
	if fein >= 1 then
		for _, s in { -1, 1 } do ecke(b, s, 1.26, 2.07, 1.4, 0.6, 0.2, 0.56, ROT2, GLATT) end
	end
	-- obere Zähne: zwei Reißzähne an der Schnauze, dazwischen und seitlich kleinere
	local gross = if klein then 1.25 else 1
	for _, s in { -1, 1 } do
		b.gruppe = "zahnV"
		dorn(b, CF(s * 1.08, 2.0, 2.16) * W(PI, PI, s * 0.06), 0.86 * gross, 0.36 * gross, 0.3, if fein >= 2 then 4 else 2, ZAHN, GLATT)
		if fein >= 2 then dorn(b, CF(s * 0.46, 2.0, 2.2) * W(PI, PI, 0), 0.42, 0.26, 0.15, zt, ZAHN, GLATT) end
		b.gruppe = "zahnS"
		dorn(b, CF(s * 1.74, 2.0, 1.36) * W(PI, PI, 0), 0.6 * gross, 0.32 * gross, 0.24, zt, ZAHN, GLATT)
		b.gruppe = "d"
		if fein >= 2 then
			dorn(b, CF(s * 1.22, 2.0, 1.72) * W(PI, PI / 2, 0), 0.46, 0.3, 0.15, 1, ZAHN, GLATT)
			b.aussen = true
			for i = 0, if fein >= 3 then 1 else 0 do dorn(b, CF(s * 1.84, 2.0, 0.78 - i * 0.6) * W(PI, PI / 2, 0), 0.5 - 0.06 * i, 0.32, 0.15, 1, ZAHN, GLATT) end
			b.aussen = false
		end
	end
	b.aussen = true -- von hier bis zu den Hörnern: verschwindet hinter dem offenen Maul
	-- Schädel: unten breit, oben schmaler, Stirn und Seiten schräg
	b.q(3.5, 0.6, 2.62, CF(0, 2.46, 0), HAUT, GLATT)
	b.q(2.5, 0.5, 1.5, CF(0, 3.0, -0.3), HAUT, GLATT)
	b.t(KEIL, V(2.5, 0.5, 0.86), CF(0, 3.0, 0.88) * W(0, PI, 0), HAUT2, GLATT)
	b.t(KEIL, V(2.5, 0.5, 0.26), CF(0, 3.0, -1.18), HAUT, GLATT)
	for _, s in { -1, 1 } do b.t(KEIL, V(2.3, 0.5, 0.5), CF(s * 1.5, 3.0, -0.12) * W(0, -s * PI / 2, 0), HAUT, GLATT) end
	-- Schnauze: fällt nach vorn ab, vorn zwei Nüstern
	b.q(2.3, 0.36, 1.0, CF(0, 2.34, 1.66), HAUT2, GLATT)
	b.t(KEIL, V(1.9, 0.44, 1.24), CF(0, 2.74, 1.5) * W(0, PI, 0), HAUT2, GLATT)
	if fein >= 1 then
		for _, s in { -1, 1 } do ecke(b, s, 1.15, 2.34, 1.31, 0.58, 0.36, 0.5, HAUT2, GLATT) end
	end
	for _, s in { -1, 1 } do
		if fein >= 2 then
			b.ei(0.56, 0.44, 0.66, CF(s * 0.62, 2.58, 1.92), HAUT2, GLATT)
			b.ei(0.26, 0.2, 0.2, CF(s * 0.62, 2.6, 2.2) * W(0, 0, s * 0.4), SCHWARZ, GLATT)
			b.q(0.16, 0.09, 0.05, CF(s * 0.62, 2.56, 2.285) * W(0, 0, s * 0.4), L, M.Neon, 1)
		else
			b.kugel(0.13, CF(s * 0.6, 2.42, 2.1), SCHWARZ, GLATT)
		end
	end
	-- Augen: glühend mit senkrechtem Schlitz; darüber schwere Brauen
	for _, s in { -1, 1 } do
		local n = if s < 0 then "L" else "R"
		local a = auge(s)
		local g = if klein then 1.22 else 1
		b.gruppe, b.aussen = "braue" .. n, fein < 2 -- Augen und Brauen bleiben auch beim offenen Maul zu sehen
		b.ei(1.06 * g, 0.72 * g, 0.4, a * CF(0, 0, -0.1), SCHWARZ:Lerp(HAUT, 0.35), GLATT)
		b.aussen = false
		if not wahl.gesperrt then
			b.gruppe = "auge" .. n
			b.ei(0.88 * g, 0.54 * g, 0.36, a, C.auge, M.Neon)
			b.gruppe = "pupille" .. n
			b.ei(0.15 * g, 0.5 * g, 0.14, a * CF(-s * 0.04, 0, 0.15), SCHWARZ:Lerp(HAUT, 0.12), GLATT)
		end
		if wahl.gesperrt or innen then
			b.gruppe, b.aussen = "lid" .. n, true
			b.ei(0.98 * g, 0.62 * g, 0.42, a * (if wahl.gesperrt then LID_ZU else LID_AUF), HAUT2, GLATT)
		end
		b.gruppe, b.aussen = "braue" .. n, false
		b.q(1.34, 0.25, 0.72, a * CF(s * 0.06, 0.42 * g, 0.03) * W(0.16, 0, s * 0.06), ROT, GLATT)
		b.gruppe, b.aussen = "d", true
		if fein >= 2 then b.q(1.0, 0.16, 0.44, a * CF(s * 0.16, 0.6, -0.04) * W(0.16, 0, s * 0.1), ROT2, GLATT) end
		if fein >= 1 then b.t(KEIL, V(0.3, 0.26, 0.5), a * CF(s * 0.9, 0.42, -0.02) * W(0.16, s * PI / 2 + PI, 0) * W(0, 0, 0), ROT, GLATT) end
		if fein >= 2 then b.q(0.8, 0.14, 0.3, a * CF(s * 0.05, -0.34, 0) * W(-0.2, 0, s * 0.1), HAUT2, GLATT) end -- Wange unter dem Auge
		-- Backenstacheln: ein Fächer an jeder Seite
		for i = 0, if fein >= 2 then 2 elseif fein == 1 then 0 else 1 do
			dorn(b, CF(s * 1.72, 2.6 - i * 0.26, 0.3 - i * 0.42) * W(-0.7 - i * 0.12, 0, -s * (1.05 + i * 0.22)), 0.95 - i * 0.14, 0.42, 0.16, if fein >= 3 then 2 else 1, { ROT, ROT2 }, GLATT)
		end
		if fein >= 1 then b.t(KEIL, V(0.06, 0.9, 0.95), CF(s * 2.02, 2.32, -0.2) * W(0, -s * PI / 2 - s * 0.5, 0) * W(0, 0, 0.1), HAUT2, GLATT) end
		-- Hörner: erst nach außen, dann im Bogen steil nach oben
		-- (sie bleiben auch beim offenen Maul stehen: Der Film stellt sie links und rechts daneben auf)
		b.gruppe, b.aussen = "horn" .. n, false
		local h0 = CF(s * 1.12, 2.98, -0.35) * W(-0.72, 0, -s * 1.1)
		if klein then
			horn(b, h0, 5, 0.54, 0.44, W(0.2, 0, s * 0.31), HORN, HORN2)
		else
			horn(b, h0, if fein >= 3 then 7 elseif fein == 2 then 6 else 4, if fein >= 3 then 0.38 elseif fein == 2 then 0.44 else 0.6, 0.37, W(if fein >= 3 then 0.13 elseif fein == 2 then 0.17 else 0.23, 0, s * (if fein >= 3 then 0.21 elseif fein == 2 then 0.25 else 0.4)), HORN, HORN2)
		end
		b.gruppe, b.aussen = "d", true
		if fein >= 2 then dorn(b, CF(s * 1.42, 2.95, -0.95) * W(-0.9, 0, -s * 0.7), 0.7, 0.26, 0.24, 2, ZAHN, GLATT) end -- kleines Horn dahinter
	end
	-- Rückenkamm: Stacheln von der Stirn nach hinten
	for i = 0, ({ 2, 2, 3, 4 })[fein + 1] do
		local u = i / ({ 2, 2, 3, 4 })[fein + 1]
		local h = 0.5 + 0.34 * sin(u * PI)
		b.t(KEIL, V(0.17, h * (if klein then 1.3 else 1), 0.58), CF(0, 3.18 + h / 2 - 0.12 * (1 - u) - 0.1 * u, 0.86 - u * 1.7), if i % 2 == 0 then ROT else ROT2, GLATT)
	end
	if fein >= 2 then
		-- Schuppen auf der Stirn und der Nase
		for i, p in { { 0, 3.1, 0.92, 0.5 }, { -0.42, 2.98, 1.0, 0.4 }, { 0.42, 2.98, 1.0, 0.4 }, { 0, 2.86, 1.42, 0.38 }, { 0, 2.72, 1.76, 0.3 } } do
			b.q(p[4], 0.1, p[4], CF(p[1], p[2], p[3]) * W(if i <= 3 then 0.5 else 0.36, 0, 0) * W(0, PI / 4, 0), if i % 2 == 1 then ROT else ROT2, GLATT)
		end
	end
	b.aussen = false
	-- Gaumen: dunkles Fleisch mit Querrippen, hinten glüht der Rachen
	if innen then
		b.gruppe = "gaumen"
		b.q(3.3, 0.06, 2.4, CF(0, 1.955, 0), C.fleisch, GLATT)
		b.q(2.1, 0.06, 0.94, CF(0, 1.955, 1.6), C.fleisch, GLATT)
		b.ei(2.2, 0.3, 1.0, CF(0, 1.96, -0.72), L, M.Neon)
		for _, s in if fein >= 2 then { -1, 1 } else {} do ecke(b, s, 1.05, 1.955, 1.2, 0.5, 0.06, 0.5, C.fleisch, GLATT) end
		if fein >= 2 then
			for i = 0, 2 do
				local z = -0.1 + i * 0.8
				local x = if z > 1.2 then 0.92 else 1.5
				b.q(x * 1.9, 0.13, 0.17, CF(0, 1.92, z), C.fleisch:Lerp(C.zunge, 0.3), GLATT)
			end
		end
	end
	b.gruppe = "k"

	-- Kreisende Platten mit Krallenspuren
	if not wahl.gesperrt and fein >= 1 then
		local n = if fein == 1 then 2 else 4
		local e = st.eigen :: any
		local bahn = CF(0, e.bahnHoch, 0) * W(e.bahnKipp, 0, 0) -- vorn tief, hinten hoch: So ziehen sie nie vor dem Gesicht vorbei
		for i = 1, n do
			local a = i % 2 == 0
			b.gruppe = if a and fein >= 2 then "plattenA" else "plattenB"
			b.aussen = not a -- beim offenen Maul kreist nur noch jede zweite
			local c = bahn * W(0, i * 2 * PI / n + (if fein == 1 then 1.5 else 0.5), 0) * CF(0, 0, if a then 3.15 else 2.95) * W(-0.3, 0, 0)
			if fein >= 3 then b.schild(0.6, 0.6, 0.09, 0.13, c, EISEN, M.Metal) else b.q(0.54, 0.54, 0.09, c, EISEN, M.Metal) end
			for k = -1, 1 do
				if (fein == 2 and k == 1) or (fein == 1 and k ~= 0) then continue end
				b.q(0.065, 0.42 - 0.1 * math.abs(k), 0.12, c * CF(k * 0.14, -k * 0.03, 0) * W(0, 0, -0.32), if k == 0 then LH else L, M.Neon, 1)
			end
		end
		b.gruppe, b.aussen = "k", false
	end
	if wahl.gesperrt then Truhenkasten.kette(b, 2.3, 2.3, 1.55) end
end

local FORM: Truhenkasten.Form = {
	bauen = bauen,
	scharnier = SCHARNIER, schloss = SCHLOSS, schlossTief = -1.84, mund = V(0, 2.0, 0.2), fuge = V(0, 1.92, 2.2), kante = Vector2.new(2.0, 1.6),
	bild = { mitte = V(0, 1.72, 0.2), weit = 16.4, winkel = PI + 0.36, hoch = 3.0 },
	lobby = 0.95,
	amDeckel = { hornL = true, hornR = true, zahnV = true, zahnS = true, gaumen = true, braueL = true, braueR = true, lidL = true, lidR = true, augeL = true, augeR = true, pupilleL = true, pupilleR = true },
}
return FORM
