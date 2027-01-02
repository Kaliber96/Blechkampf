--!strict
-- Form der GEWÖHNLICHEN Truhe (Stufe 1, Blechkiste): altes Holz, Eisenbänder, ein Blechflicken und ein Vorhängeschloss.
-- Maße in Studs: Sie steht auf y = 0, vorn ist +z; zu ist sie etwa 4,1 breit, 2,9 tief und 3,2 hoch.
-- Farben und Zeiten: Truhen.luau, Eintrag „gewoehnlich“; besondere Filmteile: client/Truhenszene1.luau; Bauteile: Truhenkasten.luau.
-- Eigene bewegliche Teile: buegel (Bügel des Schlosses), haspe (Überwurf am Deckel), flick (loser Blechflicken), gl und gr (Seilgriffe links und rechts).
local Truhen = require(script.Parent.Truhen)
local Truhenkasten = require(script.Parent.Truhenkasten)

local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, PI = math.sin, math.cos, math.pi
local STEHT, VORN = Truhenkasten.STEHT, Truhenkasten.VORN
local KEIL = Enum.PartType.Wedge

local HALB = 1.12 -- so weit neben der Mitte laufen die beiden Eisenbänder
local Y1 = 2.17 -- hier beginnt die Wölbung des Deckels
local SCHARNIER = V(0, 2.06, -1.42)
local SCHLOSS = CF(0, 1.2, 1.62)
-- Wölbung: sieben Bretter im Bogen
local DECKEL: { { number } } = {}
for i = 0, 7 do table.insert(DECKEL, { 1.36 * cos(PI * i / 7), 0.96 * sin(PI * i / 7) }) end

local function bauen(b: Truhenkasten.Bau, st: Truhen.Stufe, wahl: Truhenkasten.Wahl)
	local fein, innen = b.fein, wahl.innen == true
	local C = st.farben
	local HOLZ = { C.holz, C.holz3, C.holz2, C.holz4 }
	local RITZE, EISEN, DUNKEL, BLANK, MESSING = C.ritze, C.stahl2, C.stahl, C.blank, C.messing
	local HELL = C.hell

	if fein == 0 then
		-- Kleinbild und Lobby: dieselbe Kiste aus höchstens dreißig Teilen, Wölbung und Bänder als Walzen
		for _, s in { -1, 1 } do b.q(0.5, 0.22, 2.9, CF(s * 1.35, 0.11, 0), C.holz4, M.Wood) end
		b.q(3.92, 0.8, 2.64, CF(0, 0.62, 0), C.holz, M.Wood)
		b.q(3.88, 0.09, 2.6, CF(0, 1.06, 0), RITZE)
		b.q(3.96, 0.8, 2.68, CF(0, 1.5, 0), C.holz2, M.Wood)
		b.q(4.04, 0.18, 2.86, CF(0, 0.3, 0), DUNKEL, M.Metal)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do b.q(0.36, 1.7, 0.36, CF(x * 1.86, 1.1, z * 1.28), DUNKEL, M.Metal) end
			b.q(0.42, 1.6, 0.1, CF(x * HALB, 1.12, 1.38), EISEN, M.Metal)
			b.kugel(0.13, CF(x * HALB, 1.55, 1.42), BLANK, M.Metal)
			b.kugel(0.13, CF(x * HALB, 0.75, 1.42), BLANK, M.Metal)
		end
		b.gruppe = "flick"
		b.q(0.62, 0.5, 0.08, CF(0.62, 0.72, 1.36) * W(0, 0, -0.16), C.blech, M.CorrodedMetal)
		b.gruppe = "s"
		b.q(0.86, 0.74, 0.34, SCHLOSS, MESSING, M.Metal)
		b.z(0.38, 0.21, SCHLOSS * VORN, DUNKEL)
		b.z(0.42, 0.13, SCHLOSS * CF(0, 0.02, 0) * VORN, HELL, M.Neon, 1.3)
		b.gruppe = "buegel"
		b.z(0.16, 0.27, SCHLOSS * CF(0, 0.42, -0.04) * VORN, BLANK, M.Metal)
		b.gruppe = "d"
		b.q(4.06, 0.2, 2.9, CF(0, 2.08, 0), DUNKEL, M.Metal)
		b.z(3.86, 1.32, CF(0, 1.86, 0), C.holz3, M.Wood)
		b.z(3.94, 1.04, CF(0, 1.96, 0), C.holz4, M.Wood)
		for _, x in { -1, 1 } do b.z(0.42, 1.39, CF(x * HALB, 1.86, 0), EISEN, M.Metal) end
		b.gruppe = "haspe"
		b.q(0.52, 0.72, 0.12, CF(0, 1.94, 1.48), EISEN, M.Metal)
		b.gruppe = "k"
		if wahl.gesperrt then Truhenkasten.kette(b, 2.15, 1.72, 1.3) end
		return
	end

	-- Zwei Kufen, darauf vier Reihen Bretter. Jede Reihe ist ein wenig anders breit und anders braun: So fängt jede Kante Licht
	for _, s in { -1, 1 } do b.q(0.46, 0.22, 2.96, CF(s * 1.34, 0.11, 0), C.holz4, M.Wood) end
	b.q(3.66, 1.3, 2.46, CF(0, 0.86, 0), RITZE)
	local TIEF, BREIT = { 2.66, 2.6, 2.68, 2.63 }, { 3.8, 3.74, 3.84, 3.78 }
	for i = 1, 4 do
		local y = 0.13 + i * 0.4
		if i < 4 then
			b.q(BREIT[i], 0.37, TIEF[i], CF(0, y, 0), HOLZ[i], M.Wood)
		else -- die oberste Reihe ist hohl: Dort liegt der Schatz
			for _, s in { -1, 1 } do
				b.q(BREIT[i], 0.37, 0.2, CF(0, y, s * (TIEF[i] / 2 - 0.1)), HOLZ[i], M.Wood)
				b.q(0.2, 0.37, TIEF[i] - 0.4, CF(s * (BREIT[i] / 2 - 0.1), y, 0), HOLZ[i], M.Wood)
			end
			if not innen then b.q(3.5, 0.3, 2.3, CF(0, y, 0), RITZE) end
		end
	end
	if fein >= 2 then
		-- Maserung, Astlöcher, ein Stoß zwischen zwei Brettern; vorn links drei Kratzer
		b.q(0.035, 0.37, 0.02, CF(0.62, 0.93, 1.3), RITZE)
		b.q(0.035, 0.37, 0.02, CF(-1.42, 1.33, 1.34), RITZE)
		for i, x in { { -0.1, 1.42, 0.9 }, { -0.5, 0.52, 0.7 }, { -1.6, 0.84, 0.34 }, { 0.1, 0.42, 1.1 }, { 1.62, 1.22, 0.3 }, { -0.62, 1.79, 0.8 } } do
			if fein < 3 and i > 3 then break end
			local r = math.clamp(math.floor((x[2] - 0.33) / 0.4) + 1, 1, 4)
			b.q(x[3], 0.028, 0.02, CF(x[1], x[2], TIEF[r] / 2), HOLZ[r]:Lerp(RITZE, 0.42), M.Wood)
		end
		for i, x in { { 0.78, 1.36, 0.1 }, { -1.62, 0.5, 0.085 } } do
			if fein < 3 and i > 1 then break end
			local z = if x[2] > 1.1 then 1.34 else 1.33
			b.z(0.02, x[3], CF(x[1], x[2], z) * VORN, HOLZ[4]:Lerp(RITZE, 0.3), M.Wood)
			b.z(0.03, x[3] * 0.55, CF(x[1], x[2], z) * VORN, RITZE)
		end
		for i = 0, 2 do b.q(0.5 - 0.09 * i, 0.04, 0.02, CF(-0.64 - 0.04 * i, 0.86 - 0.12 * i, 1.335) * W(0, 0, -0.5), C.kratzer) end
	end
	-- Eisen: Sockelband, Ecken mit Winkeln, zwei Bänder mit Nieten, oben ein Rahmen
	if fein >= 2 then b.platte(4.02, 0.16, 2.86, 0.12, CF(0, 0.29, 0), DUNKEL, M.Metal) else b.q(4.02, 0.16, 2.86, CF(0, 0.29, 0), DUNKEL, M.Metal) end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			b.q(0.3, 1.62, 0.3, CF(x * 1.83, 1.12, z * 1.25), DUNKEL, M.Metal)
			if fein >= 2 and z > 0 then
				-- dreieckige Winkel oben und unten
				b.t(KEIL, V(0.05, 0.42, 0.42), CF(x * 1.5, 0.57, 1.375) * W(0, x * PI / 2, 0), DUNKEL, M.Metal)
				b.t(KEIL, V(0.05, 0.36, 0.36), CF(x * 1.5, 1.71, 1.375) * W(0, x * PI / 2, 0) * W(PI / 2, 0, 0), DUNKEL, M.Metal)
				for i, y in { 0.52, 1.72, 1.12 } do
					if fein >= 3 or i < 3 then b.kugel(0.065, CF(x * 1.83, y, 1.41), BLANK, M.Metal) end
				end
			end
		end
		b.q(0.36, 1.6, 0.08, CF(x * HALB, 1.12, 1.375), EISEN, M.Metal)
		if not wahl.vorn then b.q(0.36, 1.6, 0.08, CF(x * HALB, 1.12, -1.375), EISEN, M.Metal) end
		for i, y in { 0.62, 1.56, 1.1 } do
			if fein >= 3 or i < 3 then b.kugel(0.085, CF(x * HALB, y, 1.42), BLANK, M.Metal) end
		end
	end
	for _, s in { -1, 1 } do
		b.q(4.0, 0.12, 0.3, CF(0, 1.97, s * 1.28), EISEN, M.Metal)
		b.q(0.3, 0.12, 2.3, CF(s * 1.85, 1.97, 0), EISEN, M.Metal)
	end
	-- Krampe: durch sie geht der Bügel des Schlosses
	b.q(0.56, 0.36, 0.07, CF(0, 1.7, 1.37), DUNKEL, M.Metal)
	if fein >= 2 then
		b.q(0.09, 0.1, 0.26, CF(-0.1, 1.7, 1.5), BLANK, M.Metal)
		b.q(0.09, 0.1, 0.26, CF(0.1, 1.7, 1.5), BLANK, M.Metal)
	end
	-- Blechflicken, schief angenagelt: Ein Nagel fehlt, darunter läuft Rost. Er sitzt lose und klappert
	if fein >= 2 then
		b.q(0.05, 0.3, 0.02, CF(0.4, 0.44, 1.345), C.rost:Lerp(RITZE, 0.35))
		b.q(0.04, 0.2, 0.02, CF(0.82, 0.42, 1.345), C.rost:Lerp(RITZE, 0.35))
	end
	b.gruppe = "flick"
	local f = CF(0.6, 0.78, 1.37) * W(0, 0, -0.13)
	b.schild(0.74, 0.56, 0.06, 0.06, f, C.blech, M.CorrodedMetal)
	if fein >= 2 then
		b.q(0.26, 0.17, 0.07, f * CF(0.2, -0.14, 0), C.rost, M.CorrodedMetal)
		b.q(0.16, 0.1, 0.07, f * CF(-0.27, 0.19, 0), C.rost, M.CorrodedMetal)
		for i, x in { { -0.29, 0.2 }, { 0.29, 0.2 }, { 0.29, -0.2 } } do
			if fein >= 3 or i < 3 then b.kugel(0.05, f * CF(x[1], x[2], 0.03), BLANK, M.Metal) end
		end
		b.z(0.02, 0.045, f * CF(-0.29, -0.2, 0.028) * VORN, RITZE)
	end
	b.gruppe = "k"
	-- Seiten: Griffe aus Seil
	b.aussen = true
	for _, s in if fein >= 2 then { -1, 1 } else {} do
		for _, z in { -1, 1 } do
			b.q(0.09, 0.3, 0.26, CF(s * 1.92, 1.4, z * 0.52), DUNKEL, M.Metal)
			b.z(0.2, 0.09, CF(s * 2.0, 1.4, z * 0.52), BLANK, M.Metal)
		end
		b.gruppe = if s < 0 then "gl" else "gr"
		local n = if fein >= 3 then 5 else 3
		for i = 1, n do
			local function p(u: number): Vector3 return V(s * 2.06, 1.4 - 0.46 * sin(PI * u), -0.52 * cos(PI * u)) end
			local a, e = p((i - 1) / n), p(i / n)
			b.z((e - a).Magnitude + 0.06, 0.07, CFrame.lookAt((a + e) / 2, e) * W(0, PI / 2, 0), if i % 2 == 0 then C.seil:Lerp(RITZE, 0.25) else C.seil, M.Leather)
		end
		b.gruppe = "k"
	end
	b.aussen = false
	-- Rückseite: zwei lange Scharniere und ein quer angenageltes Brett – anders als vorn
	if not wahl.vorn then
		for _, s in { -1, 1 } do
			if fein >= 2 then b.z(0.5, 0.1, CF(SCHARNIER + V(s * HALB, 0, 0)), BLANK, M.Metal) end
			b.kugel(0.085, CF(s * HALB, 0.62, -1.42), BLANK, M.Metal)
			b.kugel(0.085, CF(s * HALB, 1.56, -1.42), BLANK, M.Metal)
		end
		b.q(1.86, 0.34, 0.09, CF(0, 1.0, -1.36) * W(0, 0, 0.42), C.holz3, M.Wood)
		if fein >= 2 then
			for _, s in { -1, 1 } do b.kugel(0.05, CF(0, 1.0, -1.41) * W(0, 0, 0.42) * CF(s * 0.8, 0.06 * s, 0), DUNKEL, M.Metal) end
			b.z(0.02, 0.1, CF(-0.55, 1.4, -1.34) * VORN, RITZE)
			b.q(1.0, 0.028, 0.02, CF(0.3, 0.45, -1.33), C.holz:Lerp(RITZE, 0.42))
		end
	end
	-- Innen: Holzwolle, darauf Münzen, ein Zahnrad und ein Schraubenschlüssel
	if innen then
		b.q(3.3, 0.05, 2.14, CF(0, 1.53, 0), HELL, M.Neon, 1.2)
		b.ei(3.2, 0.66, 2.0, CF(0, 1.56, 0), C.wolle, M.Leather)
		b.ei(2.3, 0.74, 1.5, CF(0.1, 1.64, 0.06), C.schatz, M.Metal)
		for i = 1, if fein >= 3 then 7 elseif fein >= 2 then 6 else 0 do
			local w = i * 2.4
			b.q(0.62, 0.05, 0.05, CF(cos(w) * 1.3, 1.84 + 0.05 * (i % 3), sin(w) * 0.78) * W(0.3 * sin(i * 1.7), w * 1.7, 0.35 * cos(i * 2.1)), if i % 2 == 0 then C.wolle else C.wolle:Lerp(HELL, 0.35), M.Leather)
		end
		for i = 0, ({ 3, 5, 6 })[fein] do
			local w, r = i * 2.4, 0.16 + 0.62 * math.sqrt((i + 0.5) / 9)
			local x, z = cos(w) * r, sin(w) * r
			b.z(0.07, 0.21, CF(0.1 + x * 1.2, 1.7 + 0.34 * math.sqrt(math.max(0.05, 1 - x * x - z * z)), 0.06 + z * 0.8) * W(z * 0.6, 0, -x * 0.6) * STEHT, st.gold[i % #st.gold + 1], M.Metal)
		end
		if fein >= 2 then
			local c = CF(-0.96, 2.1, -0.3) * W(-0.8, -0.3, 0.2)
			b.z(0.12, 0.3, c * VORN, EISEN, M.Metal)
			for k = 0, 2 do b.q(0.78, 0.15, 0.1, c * W(0, 0, k * PI / 3), EISEN, M.Metal) end
			b.z(0.14, 0.12, c * VORN, RITZE)
			local s = CF(1.06, 2.08, -0.22) * W(-0.3, 0.2, -0.5)
			b.q(0.15, 0.95, 0.08, s, BLANK, M.Metal)
			for _, i in { -1, 1 } do b.q(0.11, 0.3, 0.1, s * CF(i * 0.13, 0.56, 0) * W(0, 0, -i * 0.25), BLANK, M.Metal) end
		end
	end

	-- Vorhängeschloss: Messingkörper mit dunkler Scheibe, das Schlüsselloch leuchtet
	b.gruppe = "s"
	local o = SCHLOSS
	b.schild(0.84, 0.72, 0.32, 0.09, o, MESSING, M.Metal)
	b.z(0.36, 0.23, o * VORN, DUNKEL, M.Metal)
	b.z(0.39, 0.085, o * CF(0, 0.06, 0) * VORN, HELL, M.Neon, 1.3)
	b.t(KEIL, V(0.39, 0.2, 0.05), o * CF(-0.025, -0.07, 0) * W(0, PI / 2, 0), HELL, M.Neon, 1.3)
	b.t(KEIL, V(0.39, 0.2, 0.05), o * CF(0.025, -0.07, 0) * W(0, -PI / 2, 0), HELL, M.Neon, 1.3)
	if fein >= 2 then
		for _, s in { -1, 1 } do b.q(0.86, 0.07, 0.34, o * CF(0, s * 0.25, 0), MESSING:Lerp(BLANK, 0.35), M.Metal) end
		for _, s in if fein >= 3 then { -1, 1 } else {} do
			b.kugel(0.045, o * CF(s * 0.31, 0.13, 0.16), DUNKEL, M.Metal)
			b.kugel(0.045, o * CF(s * 0.31, -0.13, 0.16), DUNKEL, M.Metal)
		end
	end
	b.gruppe = "buegel"
	for _, s in { -1, 1 } do b.z(0.34, 0.07, o * CF(s * 0.23, 0.46, -0.04) * STEHT, BLANK, M.Metal) end
	for i = -1, 1 do b.z(if i == 0 then 0.26 else 0.22, 0.07, o * CF(i * 0.18, if i == 0 then 0.75 else 0.69, -0.04) * W(0, 0, -i * 0.85), BLANK, M.Metal) end

	-- Deckel: Eisenrahmen, sieben Bretter im Bogen, eins davon abgebrochen und eins geflickt
	b.gruppe = "d"
	if fein >= 2 then b.platte(4.08, 0.15, 2.9, 0.12, CF(0, 2.105, 0), DUNKEL, M.Metal) else b.q(4.08, 0.15, 2.9, CF(0, 2.105, 0), DUNKEL, M.Metal) end
	b.aussen = true
	-- Füllung: drei Schichten mit Schrägen; an den Seiten sieht man sie als Stirnholz zurückstehen
	for i = 1, 3 do
		local a, e = DECKEL[i], DECKEL[i + 1]
		local y0, y1, z0, z1 = a[2] * 0.93, e[2] * 0.93, a[1] * 0.93, e[1] * 0.93
		b.q(3.62, y1 - y0, z1 * 2, CF(0, Y1 + (y0 + y1) / 2, 0), C.holz4, M.Wood)
		for _, s in { -1, 1 } do b.t(KEIL, V(3.62, y1 - y0, z0 - z1), CF(0, Y1 + (y0 + y1) / 2, s * (z0 + z1) / 2) * W(0, if s > 0 then PI else 0, 0), C.holz4, M.Wood) end
	end
	local umriss = Truhenkasten.umriss(DECKEL, 0.02)
	local function brett(i: number, x: number, breit: number, dick: number, hoch: number, farbe: Color3, dreh: number?)
		local p, q = umriss[i], umriss[i + 1]
		local d = q - p
		b.q(breit, dick, d.Magnitude - 0.03, CF(0, Y1, 0) * CF((p + q) / 2) * W(math.atan2(d.Y, -d.Z), 0, 0) * CF(x, hoch - dick / 2, 0) * W(0, dreh or 0, 0), farbe, M.Wood)
	end
	local TON = { 3, 1, 4, 2, 3, 4, 1 }
	for i = 1, 7 do
		if i == 3 and fein >= 2 then -- abgebrochen: rechts fehlt ein Stück
			brett(i, -0.24, 3.38, 0.14, 0, HOLZ[TON[i]])
		else
			brett(i, ({ 0, 0.03, 0, -0.03, 0.02, 0, 0 })[i], ({ 3.86, 3.9, 3.86, 3.92, 3.88, 3.86, 3.86 })[i], 0.14, 0.012 * (i % 2), HOLZ[TON[i]])
		end
	end
	if fein >= 2 then
		brett(2, -0.16, 1.05, 0.07, 0.07, C.holz3:Lerp(C.kratzer, 0.25), 0.12)
		if fein >= 3 then
			local p, q = umriss[2], umriss[3]
			local d = q - p
			for _, s in { -1, 1 } do b.kugel(0.045, CF(0, Y1, 0) * CF((p + q) / 2) * W(math.atan2(d.Y, -d.Z), 0, 0) * CF(-0.16 + s * 0.42, 0.075, -s * 0.05), BLANK, M.Metal) end
		end
	end
	for _, s in { -1, 1 } do
		Truhenkasten.band(b, s * HALB, 0.36, Y1, DECKEL, 0.09, 0.09, EISEN, M.Metal, 1, if fein >= 2 then 7 else 5)
		for i, k in { 1, 3, 2 } do
			if (fein < 2 and i > 1) or (fein < 3 and i > 2) then break end
			local p, q = umriss[k], umriss[k + 1]
			b.kugel(0.085, CF(s * HALB, Y1, 0) * CF((p + q) / 2 + (V(0, q.Z - p.Z, p.Y - q.Y).Unit * -0.08)), BLANK, M.Metal)
		end
		if fein >= 2 and not wahl.vorn then b.q(0.36, 0.3, 0.08, CF(s * HALB, 2.16, -1.46), EISEN, M.Metal) end
	end
	b.aussen = false
	-- Innenseite des Deckels: Sackleinen mit Naht, zwei Leisten
	if innen then
		b.q(3.7, 0.05, 2.52, CF(0, 2.02, 0), HOLZ[4], M.Wood)
		b.q(3.3, 0.04, 2.14, CF(0, 1.99, 0), C.samt, M.Leather)
		for _, s in { -1, 1 } do b.q(0.26, 0.07, 2.5, CF(s * HALB, 1.97, 0), HOLZ[2], M.Wood) end
		if fein >= 2 then
			b.q(0.9, 0.03, 0.7, CF(0.16, 1.965, 0.24) * W(0, 0.2, 0), C.samt:Lerp(C.rost, 0.5), M.Leather)
			for i = -1, 1 do b.q(0.05, 0.03, 0.16, CF(0.16, 1.95, 0.24) * W(0, 0.2, 0) * CF(i * 0.27, 0, 0.34), C.seil, M.Leather) end
			for _, s in { -1, 1 } do for _, z in if fein >= 3 then { -1, 1 } else {} do b.kugel(0.06, CF(s * HALB, 1.935, z * 1.0), BLANK, M.Metal) end end
		end
	end
	-- Überwurf: Eisenlasche mit Schlitz, hängt am Deckel und greift über die Krampe
	b.gruppe = "haspe"
	b.schild(0.46, 0.68, 0.06, 0.07, CF(0, 1.86, 1.5), EISEN, M.Metal)
	b.z(0.5, 0.08, CF(0, 2.2, 1.49), BLANK, M.Metal)
	if fein >= 2 then b.q(0.3, 0.16, 0.07, CF(0, 1.7, 1.5), RITZE) end
	b.gruppe = "k"

	if wahl.gesperrt then Truhenkasten.kette(b, 2.2, 1.82, 1.3) end
end

local FORM: Truhenkasten.Form = {
	bauen = bauen,
	scharnier = SCHARNIER, schloss = SCHLOSS, schlossTief = -1.02, mund = V(0, 2.05, 0), fuge = V(0, 2.03, 1.5), kante = Vector2.new(1.9, 1.4),
	bild = { mitte = V(0, 0.32, 0), weit = 11.6, winkel = PI + 0.42, hoch = 3.0 },
	lobby = 1.02,
	amDeckel = { haspe = true },
}
return FORM
