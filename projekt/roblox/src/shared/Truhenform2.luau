--!strict
-- Form der SELTENEN Truhe (Stufe 2, Große Kiste): blauer Stahl, Silberrahmen, geschliffene Steine und ein rundes Tresorschloss mit Handrad.
-- Maße in Studs: Sie steht auf y = 0, vorn ist +z; zu ist sie etwa 4,3 breit, 3,1 tief und 3,5 hoch.
-- Farben und Zeiten: Truhen.luau, Eintrag „selten“; besondere Filmteile: client/Truhenszene2.luau; Bauteile: Truhenkasten.luau.
-- Eigenes bewegliches Teil: rad (Handrad des Schlosses, dreht sich um die Mitte des Schlosses).
local Truhen = require(script.Parent.Truhen)
local Truhenkasten = require(script.Parent.Truhenkasten)

local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, PI = math.sin, math.cos, math.pi
local WEISS = Color3.new(1, 1, 1)
local STEHT, VORN, band = Truhenkasten.STEHT, Truhenkasten.VORN, Truhenkasten.band
local KEIL = Enum.PartType.Wedge

local Y1 = 2.18 -- hier beginnt die Wölbung des Deckels
local SCHARNIER = V(0, 2.04, -1.5)
local SCHLOSS = CF(0, 1.68, 1.52)
-- Wölbung: neun schmale Bleche
local N = 9
local DECKEL: { { number } } = {}
for i = 0, N do table.insert(DECKEL, { 1.36 * cos(PI * i / N), 1.0 * sin(PI * i / N) }) end

local function bauen(b: Truhenkasten.Bau, st: Truhen.Stufe, wahl: Truhenkasten.Wahl)
	local fein, innen = b.fein, wahl.innen == true
	local C = st.farben
	local L, LH, LT = C.licht, C.hell, C.tief
	local BLAU, BLAU2, NACHT, RAND, GRAU, SILBER, BLANK, NIETE = C.holz, C.holz2, C.stahl, C.stahl2, C.stein, C.silber, C.blank, C.messing
	local STEIN = { LH, L, LT, L:Lerp(WEISS, 0.2) } -- vier Töne für die Schliffflächen
	-- Geschliffener Stein auf einer Fläche: Raute mit vier Flächen, Spitze nach vorn
	local function raute(c: CFrame, g: number, hoch: number, glut: number) b.spitze(g, hoch, g, c * W(PI / 2, 0, 0) * W(0, PI / 4, 0), STEIN, M.Neon, glut) end

	if fein == 0 then
		-- Kleinbild und Lobby: höchstens 45 Teile, Wölbung und Bögen als Walzen
		b.q(4.3, 0.3, 3.1, CF(0, 0.36, 0), GRAU, M.Metal)
		b.q(4.08, 1.5, 2.74, CF(0, 1.2, 0), BLAU, M.Metal)
		b.q(4.12, 0.2, 2.94, CF(0, 1.92, 0), SILBER, M.Metal)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				if z > 0 or not wahl.vorn then b.kugel(0.3, CF(x * 1.76, 0.22, z * 1.22), GRAU, M.Metal) end
				b.z(1.4, 0.36, CF(x * 1.84, 1.2, z * 1.24) * STEHT, SILBER, M.Metal)
			end
			b.q(1.0, 0.94, 0.1, CF(x * 0.98, 1.04, 1.38), NACHT, M.Metal)
			b.q(0.56, 0.56, 0.12, CF(x * 0.98, 1.04, 1.4) * W(0, 0, PI / 4), BLANK, M.Metal)
			b.q(0.36, 0.36, 0.16, CF(x * 0.98, 1.04, 1.4) * W(0, 0, PI / 4), L, M.Neon, 0.8)
		end
		b.gruppe = "s"
		b.z(0.24, 0.66, SCHLOSS * VORN, BLANK, M.Metal)
		b.z(0.3, 0.52, SCHLOSS * VORN, NACHT, M.Metal)
		b.z(0.36, 0.3, SCHLOSS * VORN, LH, M.Neon, 1.2)
		b.gruppe = "rad"
		for k = 0, 5 do b.q(0.24, 0.2, 0.18, SCHLOSS * W(0, 0, k * PI / 3 + PI / 2) * CF(0.73, 0, 0.06), BLANK, M.Metal) end -- nur die Griffe: Speichen sähen so klein wie ein Stern aus
		b.gruppe = "d"
		b.q(4.18, 0.18, 3.0, CF(0, 2.1, 0), SILBER, M.Metal)
		b.z(3.6, 1.32, CF(0, 1.88, 0), BLAU2, M.Metal)
		for _, s in { -1, 1 } do
			b.z(0.52, 1.44, CF(s * 1.76, 1.88, 0), SILBER, M.Metal)
			b.z(0.54, 1.06, CF(s * 1.76, 2.06, 0), NACHT, M.Metal)
		end
		b.z(0.62, 1.38, CF(0, 1.88, 0), SILBER, M.Metal)
		b.z(0.26, 1.43, CF(0, 1.88, 0), L, M.Neon, 0.7)
		b.z(0.2, 0.44, CF(0, 3.32, 0) * STEHT, BLANK, M.Metal)
		b.spitze(0.62, 0.34, 0.62, CF(0, 3.4, 0) * W(0, PI / 4, 0), STEIN, M.Neon)
		b.gruppe = "k"
		if wahl.gesperrt then Truhenkasten.kette(b, 2.3, 1.95, 1.3) end
		return
	end

	-- Kugelfüße, Sockel in zwei Stufen
	for _, x in { -1, 1 } do
		for _, z in if fein < 2 then { 1 } else { -1, 1 } do
			b.kugel(0.28, CF(x * 1.74, 0.24, z * 1.2), GRAU, M.Metal)
		end
	end
	if fein >= 2 then
		b.platte(4.32, 0.22, 3.12, 0.36, CF(0, 0.42, 0), GRAU, M.Metal)
		b.q(4.04, 0.1, 2.84, CF(0, 0.58, 0), SILBER, M.Metal)
	else b.q(4.16, 0.24, 2.96, CF(0, 0.42, 0), GRAU, M.Metal) end
	-- Körper aus blauem Stahl mit schrägen Kanten, oben ein Rahmen (offen, wenn sie aufgehen kann)
	b.platte(3.96, 1.0, 2.76, 0.3, CF(0, 1.08, 0), BLAU, M.Metal)
	if not innen then b.q(3.86, 0.36, 2.64, CF(0, 1.74, 0), RAND, M.Metal) end
	for _, s in { -1, 1 } do
		if innen then
			b.q(3.86, 0.36, 0.24, CF(0, 1.74, s * 1.22), RAND, M.Metal)
			b.q(0.24, 0.36, 2.3, CF(s * 1.82, 1.74, 0), RAND, M.Metal)
		end
		b.q(4.02, 0.11, 0.3, CF(0, 1.95, s * 1.27), SILBER, M.Metal)
		b.q(0.3, 0.11, 2.3, CF(s * 1.86, 1.95, 0), SILBER, M.Metal)
	end
	-- Eckpfosten aus Silber mit blauen Nieten
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local c = CF(x * 1.86, 1.26, z * 1.26)
			b.pfosten(0.34, 1.4, c, SILBER, M.Metal, true)
			if (wahl.vorn or fein < 2) and z < 0 then continue end
			b.z(0.13, 0.4, c * CF(0, -0.58, 0) * STEHT, BLANK, M.Metal)
			if z > 0 then b.z(0.13, 0.4, c * CF(0, 0.62, 0) * STEHT, BLANK, M.Metal) end
			if fein >= 2 and z > 0 then
				for _, y in { -0.3, 0.34 } do
					b.kugel(0.1, c * CF(0, y, 0.3), NIETE, M.Neon, 0.6)
				end
			end
		end
	end
	-- Vorderseite: zwei gerahmte Felder, in jedem ein geschliffener Stein in silberner Raute
	for _, s in { -1, 1 } do
		local c = CF(s * 0.98, 1.08, 1.37)
		if fein >= 2 then b.schild(1.12, 0.94, 0.08, 0.1, c, SILBER, M.Metal) else b.q(1.12, 0.94, 0.08, c, SILBER, M.Metal) end
		b.schild(1.0, 0.82, 0.12, 0.09, c, NACHT, M.Metal)
		if fein >= 3 then -- oben und unten eine feine Silberlinie
			for _, i in { -1, 1 } do b.q(0.6, 0.025, 0.02, c * CF(0, i * 0.33, 0.065), SILBER, M.Metal) end
		end
		b.q(0.46, 0.46, 0.1, c * CF(0, 0, 0.05) * W(0, 0, PI / 4), BLANK, M.Metal)
		raute(c * CF(0, 0, 0.115), 0.37, 0.17, 0.95)
	end
	-- Silbersteg unter dem Schloss
	b.q(0.4, 0.62, 0.1, CF(0, 0.92, 1.39), SILBER, M.Metal)
	if fein >= 2 then
		for i = 0, 1 do b.q(0.24, 0.06, 0.12, CF(0, 0.76 + i * 0.16, 1.39), RAND, M.Metal) end
	end
	-- Fassung hinter dem Schloss: Man sieht sie erst, wenn es fort ist
	b.z(0.12, 0.52, CF(0, 1.68, 1.36) * VORN, GRAU, M.Metal)
	if fein >= 2 then
		b.z(0.14, 0.4, CF(0, 1.68, 1.36) * VORN, NACHT, M.Metal)
		b.z(0.16, 0.13, CF(0, 1.68, 1.36) * VORN, L, M.Neon, 0.6)
	end
	-- Seiten: Klappgriffe aus Silber
	b.aussen = true
	for _, s in if fein >= 2 then { -1, 1 } else {} do
		local c = CF(s * 1.98, 1.14, 0) * W(0, s * PI / 2, 0)
		b.schild(1.3, 0.7, 0.07, 0.12, c, NACHT, M.Metal)
		for _, i in { -1, 1 } do b.q(0.13, 0.42, 0.16, c * CF(i * 0.44, 0.02, 0.1), SILBER, M.Metal) end
		b.z(0.98, 0.075, c * CF(0, -0.14, 0.16), BLANK, M.Metal)
	end
	-- Rückseite: Scharnierbänder, Lüftungsschlitze und eine Prüfplakette – anders als vorn
	if not wahl.vorn then
		for _, x in { -1.05, 0, 1.05 } do
			b.q(0.4, if x == 0 then 0.5 else 1.24, 0.08, CF(x, if x == 0 then 1.68 else 1.3, -1.4), SILBER, M.Metal)
			if fein >= 2 then
				b.z(0.46, 0.11, CF(SCHARNIER + V(x, 0, 0)), BLANK, M.Metal)
				b.kugel(0.06, CF(x, 1.6, -1.45), NIETE, M.Metal)
			end
		end
		if fein >= 2 then
			for i = 0, 2 do b.q(1.1, 0.08, 0.05, CF(0, 0.8 + i * 0.18, -1.38), NACHT) end
			for _, s in { if fein >= 3 then 1 else nil } do b.schild(0.46, 0.34, 0.05, 0.05, CF(s * 1.48, 1.2, -1.385), BLANK, M.Metal) end
		end
	end
	b.aussen = false
	-- Innen: geordnete Münzrollen, ein Haufen Gold, ein blauer Stein
	if innen then
		b.q(3.4, 0.05, 2.2, CF(0, 1.6, 0), LH, M.Neon, 1.2)
		b.ei(3.1, 0.86, 1.9, CF(0, 1.62, 0), C.schatz, M.Metal)
		local GOLD = st.gold
		for i = 0, ({ 2, 5, 6 })[fein] do
			local w, r = i * 2.4, 0.2 + 0.7 * math.sqrt((i + 0.5) / 14)
			local x, z = cos(w) * r, sin(w) * r
			b.z(0.07, 0.21, CF(x * 1.35, 1.64 + 0.42 * math.sqrt(math.max(0.05, 1 - x * x * 0.9 - z * z * 0.9)), z * 0.88) * W(z * 0.75, 0, -x * 0.75) * STEHT, GOLD[i % #GOLD + 1], M.Metal)
		end
		if fein >= 2 then
			-- Münzrollen hinten links und rechts, eine angebrochen
			for i, x in { { -1.36, -0.62, 0.62 }, { -0.92, -0.78, 0.42 }, { 1.34, -0.66, 0.54 } } do
				b.z(x[3], 0.22, CF(x[1], 1.7 + x[3] / 2, x[2]) * STEHT, GOLD[i % 3 + 1], M.Metal)
				b.z(0.05, 0.235, CF(x[1], 1.7 + x[3] * 0.62, x[2]) * STEHT, GOLD[1]:Lerp(C.schatz, 0.6), M.Metal)
			end
			b.spitze(0.44, 0.32, 0.44, CF(0.62, 2.0, 0.42) * W(0.4, 0.5, 0.2), STEIN, M.Neon, 0.7)
		end
	end

	-- Schloss: silberner Ring mit Skala, in der Mitte das leuchtende Schlüsselloch
	b.gruppe = "s"
	local o = SCHLOSS
	b.z(0.2, 0.66, o * VORN, BLANK, M.Metal)
	b.z(0.24, 0.56, o * VORN, NACHT, M.Metal)
	if fein >= 2 then
		for k = 0, 3 do b.q(0.04, 0.13, 0.02, o * W(0, 0, k * PI / 2) * CF(0, 0.485, 0.125), if k == 0 then LH else SILBER, if k == 0 then M.Neon else M.Metal, 1.2) end
	end
	-- Handrad: sechs Speichen (drei Stäbe durch die Nabe) mit Kugeln, die über den Ring hinausstehen
	b.gruppe = "rad"
	b.z(0.32, 0.34, o * VORN, SILBER, M.Metal)
	for k = 0, 2 do b.z(1.3, 0.055, o * W(0, 0, k * PI / 3 + PI / 2) * CF(0, 0, 0.13), BLANK, M.Metal) end
	for k = 0, 5 do
		local d = o * W(0, 0, k * PI / 3 + PI / 2)
		b.kugel(0.1, d * CF(0.7, 0, 0.13), SILBER, M.Metal)
	end
	b.gruppe = "s"
	b.z(0.42, 0.26, o * VORN, L, M.Neon, 1.2)
	b.z(0.45, 0.2, o * VORN, NACHT, M.Metal)
	b.z(0.48, 0.07, o * CF(0, 0.05, 0) * VORN, LH, M.Neon, 1.3)
	b.t(KEIL, V(0.48, 0.17, 0.045), o * CF(-0.0225, -0.06, 0) * W(0, PI / 2, 0), LH, M.Neon, 1.3)
	b.t(KEIL, V(0.48, 0.17, 0.045), o * CF(0.0225, -0.06, 0) * W(0, -PI / 2, 0), LH, M.Neon, 1.3)
	-- Riegel: ein runder Bolzen je Seite fährt in seinen Bock zurück
	for _, s in { -1, 1 } do
		b.gruppe = if s < 0 then "l" else "r"
		b.z(0.82, 0.09, CF(s * 0.76, 1.75, 1.44), BLANK, M.Metal)
		b.gruppe = "k"
		if fein >= 2 then b.q(0.17, 0.42, 0.2, CF(s * 1.02, 1.72, 1.4), GRAU, M.Metal) end
	end

	-- Deckel: Silberrahmen, neun blaue Bleche im Bogen, zwei Bögen und ein Mittelband
	b.gruppe = "d"
	if fein >= 2 then b.platte(4.2, 0.17, 3.02, 0.34, CF(0, 2.095, 0), SILBER, M.Metal) else b.q(4.16, 0.17, 2.98, CF(0, 2.095, 0), SILBER, M.Metal) end
	b.aussen = true
	-- Füllung; an den Stirnseiten steht sie als dunkles Blech zurück
	for i = 0, 2 do
		local w0, w1 = PI / 2 * i / 3, PI / 2 * (i + 1) / 3 - (if i == 2 then 0.16 else 0)
		local z0, y0, z1, y1 = 1.27 * cos(w0), 0.93 * sin(w0), 1.27 * cos(w1), 0.93 * sin(w1)
		b.q(3.62, y1 - y0, z1 * 2, CF(0, Y1 + (y0 + y1) / 2, 0), NACHT, M.Metal)
		for _, s in { -1, 1 } do b.t(KEIL, V(3.62, y1 - y0, z0 - z1), CF(0, Y1 + (y0 + y1) / 2, s * (z0 + z1) / 2) * W(0, if s > 0 then PI else 0, 0), NACHT, M.Metal) end
	end
	local bis = if fein >= 2 then N elseif wahl.vorn then 6 else N
	for i = 1, bis do band(b, 0, 3.5, Y1, DECKEL, 0.02, 0.1, if i % 2 == 0 then BLAU2 else BLAU, M.Metal, i, i) end
	for _, s in { -1, 1 } do
		band(b, s * 1.76, 0.46, Y1, DECKEL, 0.11, 0.16, SILBER, M.Metal, 1, bis)
		if fein >= 3 then band(b, s * 1.55, 0.05, Y1, DECKEL, 0.13, 0.08, BLANK, M.Metal, 2, 5) end
		if fein >= 2 then
			local l = Truhenkasten.umriss(DECKEL, 0.11)
			for _, k in if fein >= 3 then { 2, 4 } else { 2 } do
				local m = (l[k] + l[k + 1]) / 2
				b.kugel(0.08, CF(s * 1.78, Y1 + m.Y, m.Z), NIETE, M.Neon, 0.6)
			end
			-- Stirnseiten: gefasster Stein
			local c = CF(s * 1.84, Y1 + 0.36, 0) * W(0, s * PI / 2, 0)
			b.z(0.12, 0.34, c * VORN, SILBER, M.Metal)
			b.z(0.16, 0.26, c * VORN, NACHT, M.Metal)
			raute(c * CF(0, 0, 0.09), 0.3, 0.12, 0.7)
		end
	end
	local mitte = if fein >= 2 then N else 6 -- hinten sieht es auf „Niedrig“ niemand
	band(b, 0, 0.6, Y1, DECKEL, 0.07, 0.08, SILBER, M.Metal, 1, mitte)
	band(b, 0, 0.2, Y1, DECKEL, 0.11, 0.08, L, M.Neon, 1, mitte, 0.75)
	-- Oben: großer flacher Stein in silberner Fassung
	local oben = Y1 + 1.04
	b.z(0.16, 0.5, CF(0, oben + 0.04, 0) * STEHT, BLANK, M.Metal)
	b.z(0.19, 0.4, CF(0, oben + 0.05, 0) * STEHT, NACHT, M.Metal)
	b.spitze(0.52, 0.3, 0.52, CF(0, oben + 0.13, 0) * W(0, PI / 4, 0), STEIN, M.Neon)
	if fein >= 3 then
		b.spitze(0.5, 0.2, 0.5, CF(0, oben + 0.13, 0), { L, LT, LT:Lerp(NACHT, 0.4), L }, M.Neon, 0.9)
		for k = 0, 3 do b.q(0.11, 0.24, 0.09, CF(0, oben + 0.12, 0) * W(0, k * PI / 2, 0) * CF(0, 0, 0.44) * W(-0.45, 0, 0), BLANK, M.Metal) end
	end
	if not wahl.vorn then
		for _, x in { -1.05, 1.05 } do b.q(0.4, 0.34, 0.08, CF(x, 2.2, -1.5), SILBER, M.Metal) end
	end
	b.aussen = false
	-- Innenseite des Deckels: dunkelblauer Samt in Feldern, leuchtender Rand, in der Mitte eine Raute aus Silber
	if innen then
		b.q(3.66, 0.05, 2.54, CF(0, 2.0, 0), L, M.Neon, 0.7)
		b.q(3.5, 0.05, 2.38, CF(0, 1.98, 0), NACHT, M.Metal)
		if fein < 2 then b.q(3.3, 0.07, 2.2, CF(0, 1.965, 0), C.samt, M.Leather) end
		if fein >= 2 then
			for _, s in { -1, 1 } do
				b.q(1.6, 0.07, 2.2, CF(s * 0.86, 1.965, 0), C.samt, M.Leather)
				for _, z in { -0.55, 0.55 } do b.z(1.5, 0.46, CF(s * 0.86, 2.31, z), C.samt:Lerp(WEISS, 0.1), M.Leather) end -- gesteppt: zwei Polster je Seite
			end
			b.q(0.6, 0.06, 0.6, CF(0, 1.93, 0) * W(0, PI / 4, 0), SILBER, M.Metal)
			b.q(0.44, 0.08, 0.44, CF(0, 1.925, 0) * W(0, PI / 4, 0), NACHT, M.Metal)
			b.spitze(0.34, 0.12, 0.34, CF(0, 1.885, 0) * W(PI, PI / 4, 0), STEIN, M.Neon, 0.7)
		end
	end
	b.gruppe = "k"

	if wahl.gesperrt then Truhenkasten.kette(b, 2.35, 2.0, 1.3) end
end

local FORM: Truhenkasten.Form = {
	bauen = bauen,
	scharnier = SCHARNIER, schloss = SCHLOSS, schlossTief = -1.42, mund = V(0, 2.05, 0), fuge = V(0, 2.02, 1.5), kante = Vector2.new(2.0, 1.45),
	bild = { mitte = V(0, 0.4, 0), weit = 12.4, winkel = PI + 0.42, hoch = 3.2 },
	lobby = 1,
}
return FORM
