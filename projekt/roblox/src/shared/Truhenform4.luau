--!strict
-- Form der LEGENDÄREN Truhe (Stufe 4, Titan-Kiste): Gold auf schwarzem Lack, Strahlenkamm, Ranken, gerippte Säulen, Klauenfüße, schwebende Funken.
-- Maße in Studs: Sie steht auf y = 0, vorn ist +z; zu ist sie etwa 5 breit, 3,7 tief und 3,9 hoch (ohne den Kamm oben).
-- Eigene bewegliche Teile (der Film stellt sie über lage.eigen): saeulen = alle vier Säulen fahren nach oben aus, unter ihnen kommt ein glühender Kern
-- hervor; strahl0 bis strahl4 = Strahlen des Kamms, von der Mitte nach außen; funkenA und funkenB = zwei Kränze schwebender Funken.
-- Farben und Zeiten: Truhen.luau, Eintrag „legendaer“; besondere Filmteile: client/Truhenszene4.luau; Bauteile: Truhenkasten.luau.
local Truhen = require(script.Parent.Truhen)
local Truhenkasten = require(script.Parent.Truhenkasten)

local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local KEIL = Enum.PartType.Wedge
local sin, cos, PI = math.sin, math.cos, math.pi
local WEISS = Color3.new(1, 1, 1)
local STEHT, VORN, band = Truhenkasten.STEHT, Truhenkasten.VORN, Truhenkasten.band

-- Wölbung des Deckels von vorn nach hinten { z, y }: auf „Hoch“ und „Mittel“ fast rund, sonst mit weniger Flächen
local RUND = { { 1.38, 0 }, { 1.38, 0.34 }, { 1.2, 0.72 }, { 0.84, 1.0 }, { 0.34, 1.14 }, { -0.34, 1.14 }, { -0.84, 1.0 }, { -1.2, 0.72 }, { -1.38, 0.34 }, { -1.38, 0 } }
local ECKIG = { { 1.38, 0 }, { 1.38, 0.38 }, { 0.74, 1.08 }, { -0.74, 1.08 }, { -1.38, 0.38 }, { -1.38, 0 } }
local Y1 = 2.72 -- hier beginnt die Wölbung
local SCHARNIER = V(0, 2.56, -1.42)
local SCHLOSS = CF(0, 2.06, 1.46)
local SX, SZ = 2.1, 1.34 -- Orte der Säulen

-- Spitzer Strahl aus zwei Keilen: Fuß bei c, zeigt nach +y
local function strahl(b: Truhenkasten.Bau, c: CFrame, lang: number, breit: number, dick: number, f1: Color3, f2: Color3, mat: Enum.Material)
	for _, s in { -1, 1 } do b.t(KEIL, V(dick, lang, breit / 2), c * CF(s * breit / 4, lang / 2, 0) * W(0, -s * PI / 2, 0), if s < 0 then f1 else f2, mat) end
end

local function bauen(b: Truhenkasten.Bau, st: Truhen.Stufe, wahl: Truhenkasten.Wahl)
	local fein, innen, vorn = b.fein, wahl.innen == true, wahl.vorn == true
	local C = st.farben
	local L, LH = C.licht, C.hell
	local LACK, LACK2, GOLD, GOLD2, GOLD3 = C.holz, C.holz2, C.silber, C.blank, C.stahl2
	local RUBIN, RUBIN2 = C.rubin, C.rubin2
	local RUB = { RUBIN:Lerp(WEISS, 0.4), RUBIN, RUBIN2, RUBIN }
	local klein = fein == 0

	-- Klauenfüße
	for _, x in { -1, 1 } do
		for _, z in if klein then { 1 } else { -1, 1 } do
			local c = CF(x * 1.98, 0.44, z * 1.3) * W(0, x * z * 0.5 + (if z < 0 then PI else 0), 0)
			b.kugel(if klein then 0.46 else 0.4, c, GOLD, M.Metal)
			if z < 0 and vorn then continue end
			for k = -1, 1 do
				if klein and k == 0 then continue end
				local w = c * W(0, k * 0.55, 0) * CF(0, -0.23, 0.42)
				b.aussen = true
				if fein >= 3 and z > 0 then b.q(0.17, 0.2, 0.34, w * CF(0, 0.1, -0.12) * W(0.35, 0, 0), GOLD3, M.Metal) end
				b.aussen = false
				b.t(KEIL, V(if klein then 0.24 else 0.15, 0.34, 0.46), w * CF(0, -0.02, 0.1) * W(0, PI, 0), GOLD2, M.Metal)
			end
		end
	end
	-- Sockel: zwei goldene Stufen
	if fein >= 2 then b.platte(4.6, 0.24, 3.36, 0.42, CF(0, 0.74, 0), GOLD, M.Metal) else b.q(4.5, 0.24, 3.26, CF(0, 0.74, 0), GOLD, M.Metal) end
	b.q(4.14, 0.13, 2.92, CF(0, 0.925, 0), GOLD3, M.Metal)
	if fein >= 3 then
		-- Perlstab vorn auf dem Sockel (verschwindet im Lichtstoß)
		b.aussen = true
		for i = -3, 3 do
			b.kugel(0.075, CF(i * 0.45, 0.76, 1.68), GOLD2, M.Metal)
		end
		b.aussen = false
	end
	-- Körper: schwarzer Lack, unten eine glühende Fuge
	b.q(3.86, 0.06, 2.62, CF(0, 1.02, 0), L, M.Neon, 0.7)
	b.q(3.76, 1.2, 2.52, CF(0, 1.65, 0), LACK, M.SmoothPlastic).Reflectance = 0.06
	-- oberer Rahmen; darauf die leuchtende Fuge zum Deckel
	if not innen then
		b.q(3.9, 0.3, 2.68, CF(0, 2.38, 0), GOLD, M.Metal)
		b.q(3.84, 0.07, 2.62, CF(0, 2.555, 0), L, M.Neon)
	end
	for _, s in if innen then { -1, 1 } else {} do
		b.q(3.9, 0.3, 0.26, CF(0, 2.38, s * 1.21), GOLD, M.Metal)
		b.q(0.26, 0.3, 2.42, CF(s * 1.82, 2.38, 0), GOLD, M.Metal)
		b.q(3.88, 0.07, 0.18, CF(0, 2.555, s * 1.21), L, M.Neon, 1.2)
		b.q(0.18, 0.07, 2.42, CF(s * 1.82, 2.555, 0), L, M.Neon, 1.2)
	end
	if fein >= 2 then b.q(3.94, 0.07, 2.72, CF(0, 2.24, 0), GOLD2, M.Metal) end

	-- Säulen: unten ein fester Fuß mit glühendem Kern, darüber der bewegliche Schaft mit Rippen, Kapitell und Rubinkugel
	for _, x in { -1, 1 } do
		for _, z in if klein then { 1 } else { -1, 1 } do
			local c = CF(x * SX, 0, z * SZ)
			local hinten = z < 0 and vorn
			b.gruppe = "k"
			if not klein then b.z(0.2, 0.36, c * CF(0, 0.95, 0) * STEHT, GOLD2, M.Metal) end
			if fein >= 1 and innen and not hinten then b.z(1.7, 0.13, c * CF(0, 1.85, 0) * STEHT, L, M.Neon, 1.2) end -- Kern: im Ruhezustand verdeckt
			b.gruppe = "saeulen"
			b.z(1.76, if klein then 0.25 else 0.21, c * CF(0, 1.9, 0) * STEHT, GOLD, M.Metal)
			if hinten then
				b.z(0.16, 0.34, c * CF(0, 2.8, 0) * STEHT, GOLD2, M.Metal)
				continue
			end
			local n = if z < 0 then math.min(3, fein + 2) else ({ 2, 2, 4, 4 })[fein + 1]
			for i = 1, n do b.z(if klein then 0.14 else 0.09, if klein then 0.33 else 0.28, c * CF(0, 1.06 + (i - 0.5) * 1.5 / n, 0) * STEHT, GOLD2, M.Metal) end
			b.z(0.17, if klein then 0.36 else 0.36, c * CF(0, 2.82, 0) * STEHT, GOLD2, M.Metal)
			b.kugel(if klein then 0.28 else 0.23, c * CF(0, 3.06, 0), RUBIN, M.Neon, 0.9)
		end
	end
	b.gruppe = "k"

	-- Vorderseite: auf jeder Hälfte eine große goldene Ranke, die sich um einen Rubin rollt; Blätter wachsen aus ihr heraus
	for _, s in { -1, 1 } do
		local c = CF(s * 1.02, 1.6, 1.27)
		local n = ({ 6, 7, 10, 11 })[fein + 1]
		local letzter: Vector3? = nil
		for i = 0, n do
			local u = i / n
			local w = -2.2 + u * (if fein >= 2 then 9.2 else 5.9)
			local r = if fein >= 2 then 0.56 - 0.35 * u ^ 0.8 else 0.52 - 0.16 * u
			local p = V(s * cos(w) * r * 1.12, sin(w) * r * 0.92, 0)
			local a = letzter
			if a then
				local d = p - a
				local dick = (if klein then 0.16 else 0.13) - 0.06 * u
				b.q(d.Magnitude + dick * 0.6, dick, 0.1, c * CF((a + p) / 2) * W(0, 0, math.atan2(d.Y, d.X)), if u < 0.62 or fein < 2 then GOLD2 else GOLD, M.Metal)
			end
			letzter = p
		end
		b.kugel(if klein then 0.17 else 0.145, c * CF(0, 0, 0.04), RUBIN, M.Neon)
		if fein >= 2 then
			-- Blätter (verschwinden im Lichtstoß)
			b.aussen = true
			for i, x in { { -2.2, 0.56 }, { -0.5, 0.55 }, { 0.95, 0.5 }, { 2.5, 0.46 } } do
				if fein < 3 and i % 2 == 0 then continue end
				-- liegt außen an der Ranke an und biegt sich in ihre Laufrichtung
				local p = CF(s * cos(x[1]) * x[2] * 1.12, sin(x[1]) * x[2] * 0.92, -0.01) * W(0, 0, s * (x[1] - PI / 2) + s * 0.75)
				b.t(KEIL, V(0.08, 0.3, 0.17), c * p * CF(0, 0.13, 0) * W(0, -s * PI / 2, 0), GOLD, M.Metal)
			end
			b.aussen = false
			-- goldene Rahmenlinie um das Feld
			b.q(1.72, 0.045, 0.05, CF(s * 0.98, 1.075, 1.27), GOLD, M.Metal)
			b.q(0.045, 1.1, 0.05, CF(s * 1.82, 1.62, 1.27), GOLD, M.Metal)
		end
	end
	-- Seiten: goldene Schilde mit Ringgriff
	b.aussen = true
	if fein >= 2 then
		for _, s in { -1, 1 } do
			local c = CF(s * 1.9, 1.62, 0) * W(0, s * PI / 2, 0)
			b.schild(1.5, 0.9, 0.07, 0.14, c, GOLD, M.Metal)
			b.schild(1.36, 0.76, 0.1, 0.12, c, LACK2, M.SmoothPlastic)
			b.z(0.2, 0.17, c * CF(0, 0.2, 0.05) * VORN, GOLD2, M.Metal)
			for k = 0, 2 do -- Ring aus drei Stücken, oben im Beschlag
				local w = -PI / 2 + (k - 1) * 1.3
				b.q(0.42, 0.09, 0.09, c * CF(cos(w) * 0.29, 0.06 + sin(w) * 0.29, 0.14) * W(0, 0, w + PI / 2), GOLD2, M.Metal)
			end
		end
	end
	b.aussen = false
	-- Rückseite, anders als vorn: Rautengitter aus Goldstäben mit Rubin, zwei Scharniere
	if fein >= 1 and not vorn then
		for _, s in { -1, 1 } do
			b.q(0.44, 0.9, 0.09, CF(s * 1.16, 2.1, -1.38), GOLD, M.Metal)
			b.q(0.05, 1.12, 0.05, CF(s * 1.72, 1.64, -1.27), GOLD, M.Metal)
			if fein >= 2 then
				b.kugel(0.07, CF(s * 1.16, 1.8, -1.43), GOLD2, M.Metal)
				b.z(0.24, 0.14, CF(SCHARNIER + V(s * 1.16, 0, 0)), GOLD2, M.Metal)
			end
			for _, i in { -0.6, 0.6 } do b.q(1.5, 0.07, 0.06, CF(i * 0.62, 1.56, -1.28) * W(0, 0, s * 0.82), if s > 0 then GOLD else GOLD3, M.Metal) end
		end
		b.z(0.12, 0.34, CF(0, 1.56, -1.32) * VORN, GOLD2, M.Metal)
		b.spitze(0.34, 0.16, 0.34, CF(0, 1.56, -1.37) * W(-PI / 2, 0, 0) * W(0, PI / 4, 0), RUB, M.Neon, 0.8)
	end
	-- Schatz: Goldhaufen, Münzen, Barren, Krone, Rubine
	if innen then
		b.q(3.4, 0.06, 2.16, CF(0, 2.16, 0), LH, M.Neon, 1.2)
		b.ei(3.3, 1.0, 2.05, CF(0, 2.2, 0), C.schatz, M.Metal)
		for i = 0, ({ 2, 5, 6 })[fein] or 3 do
			local w, r = i * 2.4 + 0.5, 0.2 + 0.72 * math.sqrt((i + 0.5) / 16)
			local x, z = cos(w) * r, sin(w) * r
			local y = math.sqrt(math.max(0.05, 1 - x * x * 0.9 - z * z * 0.9))
			b.z(0.07, 0.21, CF(x * 1.55, 2.22 + y * 0.48, z * 0.95) * W(z * 0.75, 0, -x * 0.75) * STEHT, st.gold[i % #st.gold + 1], M.Metal)
		end
		for i, x in { { -1.05, 2.56, 0.5, 0.4 }, { -0.8, 2.72, 0.42, -0.5 }, { 1.2, 2.5, 0.35, 1.2 } } do
			if i > fein then break end
			b.q(0.62, 0.17, 0.27, CF(x[1], x[2], x[3]) * W(0.1, x[4], 0.12), GOLD2, M.Metal)
		end
		if fein >= 2 then
			-- kleine Krone, halb im Gold versunken
			local c = CF(0.72, 2.78, 0.2) * W(0.3, 0.3, -0.22)
			b.z(0.16, 0.34, c * STEHT, GOLD2, M.Metal)
			b.z(0.18, 0.28, c * STEHT, GOLD3, M.Metal)
			for k = 0, 4 do b.t(KEIL, V(0.06, 0.24, 0.2), c * W(0, k * 2 * PI / 5, 0) * CF(0, 0.18, 0.31) * W(0, PI / 2, 0), GOLD2, M.Metal) end
			b.spitze(0.36, 0.28, 0.36, CF(-0.12, 2.64, 0.52) * W(0.5, 0.6, 0.2), RUB, M.Neon, 0.6)
		end
	end

	-- Schloss: eine Sonne mit sechzehn Strahlen, in ihrem Rubin das Schlüsselloch
	b.gruppe = "s"
	local o = SCHLOSS
	if klein then
		for k = 0, 3 do b.q(1.66, 0.17, 0.12, o * W(0, 0, k * PI / 4 + PI / 8), GOLD2, M.Metal) end
		b.z(0.24, 0.6, o * VORN, GOLD, M.Metal)
		b.z(0.32, 0.38, o * VORN, RUBIN, M.Neon)
		b.q(0.13, 0.34, 0.36, o, LACK, M.SmoothPlastic)
	else
		for k = 0, if fein >= 2 then 7 else 3 do
			local lang = k % 2 == 0 or fein < 2
			b.q(if lang then 1.72 else 1.36, if lang then 0.1 else 0.13, if lang then 0.1 else 0.13, o * W(0, 0, k * PI / (if fein >= 2 then 8 else 4)), if lang then GOLD2 else GOLD, M.Metal)
		end
		b.z(0.2, 0.5, o * VORN, GOLD, M.Metal)
		b.z(0.25, 0.43, o * VORN, GOLD2, M.Metal)
		b.z(0.28, 0.36, o * VORN, RUBIN, M.Neon, 1.2)
		b.z(0.32, 0.105, o * CF(0, 0.07, 0) * VORN, LACK, M.SmoothPlastic)
		for _, s in { -1, 1 } do b.t(KEIL, V(0.32, 0.27, 0.065), o * CF(s * 0.0325, -0.1, 0) * W(0, -s * PI / 2, 0), LACK, M.SmoothPlastic) end
		if fein >= 3 then
			b.aussen = true
			for k = 0, 3 do b.kugel(0.045, o * W(0, 0, k * PI / 2 + PI / 8) * CF(0.465, 0, 0.1), WEISS:Lerp(GOLD2, 0.5), M.Metal) end
			b.aussen = false
		end
	end
	-- Riegel
	if fein >= 1 then
		for _, s in { -1, 1 } do
			b.gruppe = if s < 0 then "l" else "r"
			b.q(0.8, 0.13, 0.13, CF(s * 0.98, 2.38, 1.4), GOLD2, M.Metal)
			b.gruppe = "k"
			b.q(0.16, 0.26, 0.2, CF(s * 1.3, 2.38, 1.4), GOLD3, M.Metal)
		end
	end

	-- Deckel
	b.gruppe = "d"
	local profil = if fein >= 3 then RUND else ECKIG
	b.q(3.92, 0.16, 2.86, CF(0, 2.66, 0), GOLD, M.Metal)
	b.aussen = true -- von hier bis zum Kamm: verschwindet hinter dem offenen Deckel
	for i = 1, #profil / 2 - 1 do
		local p, q = profil[i], profil[i + 1]
		local h, y = q[2] - p[2], Y1 + (p[2] + q[2]) / 2
		b.q(3.5, h, 2 * q[1], CF(0, y, 0), if i % 2 == 0 then LACK2 else LACK, M.SmoothPlastic)
		if p[1] > q[1] then
			for _, s in { -1, 1 } do b.t(KEIL, V(3.5, h, p[1] - q[1]), CF(0, y, s * (p[1] + q[1]) / 2) * W(0, if s > 0 then PI else 0, 0), if i % 2 == 0 then LACK2 else LACK, M.SmoothPlastic) end
		end
	end
	local letzte = if vorn and fein >= 1 then #profil - 3 else #profil - 1 -- im Film sieht niemand die Bänder hinten
	for _, s in { -1, 1 } do
		band(b, s * 1.62, if klein then 0.52 else 0.4, Y1, profil, 0.12, 0.18, GOLD, M.Metal, 1, letzte)
		if fein >= 2 then band(b, s * 1.62, 0.13, Y1, profil, 0.17, 0.1, GOLD2, M.Metal, 1, if fein >= 3 then 6 else 4) end
		if fein >= 1 then band(b, s * 0.72, 0.2, Y1, profil, 0.07, 0.12, GOLD, M.Metal, 1, if fein >= 3 then 6 else letzte) end
		if fein >= 3 then
			b.kugel(0.075, CF(s * 0.72, Y1 + 0.17, 1.48), GOLD2, M.Metal)
		end
		if fein >= 2 then
			-- Stirnseiten: goldene Scheibe mit Rubin
			local c = CF(s * 1.77, Y1 + 0.46, 0) * W(0, s * PI / 2, 0)
			b.z(0.1, 0.4, c * VORN, GOLD, M.Metal)
			b.spitze(0.4, 0.14, 0.4, c * CF(0, 0, 0.04) * W(PI / 2, 0, 0), RUB, M.Neon, 0.8)
		end
		if fein >= 1 and not vorn then b.q(0.44, 0.6, 0.09, CF(s * 1.16, 2.9, -1.48), GOLD, M.Metal) end
	end
	-- Strahlenkamm: goldene Halbscheibe quer auf dem Deckel, dahinter neun Strahlen wie eine aufgehende Sonne, davor ein großer Rubin
	local oben = Y1 + 1.06
	local kamm = CF(0, oben + 0.2, 0.16)
	if fein >= 1 then b.q(1.6, 0.14, 0.5, CF(0, oben + 0.13, 0.16), GOLD3, M.Metal) end
	b.z(0.24, if klein then 0.48 else 0.5, kamm * CF(0, 0.1, 0) * VORN, GOLD, M.Metal)
	local halb = if fein <= 1 then 2 else 4
	for i = -halb, halb do
		-- Die Strahlen bleiben beim offenen Deckel stehen: Im Film geht aus ihnen hinter der Truhe eine Sonne auf (Truhenszene4). Nur die äußersten verdeckt der Deckel
		b.aussen = math.abs(i) == 4
		b.gruppe = "strahl" .. math.abs(i)
		local a = math.abs(i)
		local lang = ({ 1.36, 0.98, 1.08, 0.74, 0.8 })[a + 1]
		if klein then lang = ({ 1.5, 1.14, 0.84 })[a + 1] end
		local w = -i * (if klein then 0.5 else 1.5 / halb * 0.9)
		local hell = a % 2 == 0
		strahl(b, kamm * CF(0, 0.1, -0.02 * a) * W(0, 0, w) * CF(0, 0.3, 0), lang, if klein then 0.46 elseif hell then 0.32 else 0.25, if hell then 0.15 else 0.11, if hell then GOLD2 else GOLD, if hell then GOLD else GOLD3, M.Metal)
	end
	b.gruppe, b.aussen = "d", true
	if klein then
		b.kugel(0.28, kamm * CF(0, 0.12, 0.12), RUBIN, M.Neon)
	else
		b.z(0.3, 0.4, kamm * CF(0, 0.16, 0) * VORN, GOLD2, M.Metal)
		b.spitze(0.44, 0.2, 0.44, kamm * CF(0, 0.22, 0.14) * W(PI / 2, 0, 0) * W(0, PI / 4, 0), RUB, M.Neon)
	end
	b.aussen = false
	-- Innenseite des Deckels: roter Samt in goldenem Rahmen, in der Mitte eine Sonne
	if innen then
		b.q(3.56, 0.05, 2.5, CF(0, 2.565, 0), L, M.Neon, 0.7)
		b.q(3.4, 0.05, 2.34, CF(0, 2.545, 0), C.samt, M.Leather)
		if fein >= 2 then
			for _, i in { -1, 1 } do
				for _, z in { -1, 1 } do b.ei(1.3, 0.2, 0.98, CF(i * 0.96, 2.53, z * 0.56), C.samt:Lerp(WEISS, 0.1), M.Leather) end
			end
			for k = 0, if fein >= 3 then 3 else 1 do b.q(1.24, 0.06, 0.1, CF(0, 2.5, 0) * W(0, k * PI / 4, 0), GOLD, M.Metal) end
			b.z(0.1, 0.33, CF(0, 2.5, 0) * STEHT, GOLD2, M.Metal)
		end
	end

	-- Schwebende Funken: zwei Kränze um die ganze Truhe
	if not wahl.gesperrt then
		local n = ({ 3, 3, 4, 4 })[fein + 1]
		for i = 1, n * 2 do
			local a = i % 2 == 0
			b.gruppe = if a then "funkenA" else "funkenB"
			local w = i * PI / n + (if klein then 0.5 else 0.2)
			local g = (if klein then 0.17 else 0.11) + 0.05 * ((i * 0.618) % 1)
			b.q(g, g * 1.5, g * 0.6, CF(cos(w) * (if a then 2.95 else 2.7), 1.3 + 3 * ((i * 0.618) % 1), sin(w) * (if a then 2.3 else 2.6)) * W(0, i * 0.4 - 1, 0.78), if a then LH else L, M.Neon, 1)
		end
	end
	b.gruppe = "k"

	if wahl.gesperrt then Truhenkasten.kette(b, 2.45, 1.96, 1.72) end
end

local FORM: Truhenkasten.Form = {
	bauen = bauen,
	scharnier = SCHARNIER, schloss = SCHLOSS, schlossTief = -1.9, mund = V(0, 2.6, 0), fuge = V(0, 2.56, 1.42), kante = Vector2.new(2.1, 1.5),
	bild = { mitte = V(0, 1.62, 0), weit = 16.6, winkel = PI + 0.42, hoch = 3.4 },
	lobby = 0.92,
	amDeckel = { strahl0 = true, strahl1 = true, strahl2 = true, strahl3 = true, strahl4 = true },
}
return FORM
