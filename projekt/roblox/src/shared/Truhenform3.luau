--!strict
-- Form der EPISCHEN Truhe (Stufe 3, Mega-Kiste). Maße in Studs: Sie steht auf y = 0, vorn ist +z; zu ist sie etwa 4,9 breit, 3,6 tief und 3,5 hoch
-- (ohne den Kristall oben). Farben und Zeiten: Truhen.luau; besondere Filmteile: client/Truhenszene3.luau; Bauteile: Truhenkasten.luau.
local Truhen = require(script.Parent.Truhen)
local Truhenkasten = require(script.Parent.Truhenkasten)

local V, CF, W = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local sin, cos, PI = math.sin, math.cos, math.pi
local rgb = Color3.fromRGB
local WEISS = Color3.new(1, 1, 1)
local STEHT, VORN, band = Truhenkasten.STEHT, Truhenkasten.VORN, Truhenkasten.band

-- ---------- Episch: dunkles Pflaumenholz, violetter Stahl, geschliffene Kristalle ----------
local DECKEL = { { 1.42, 0 }, { 1.42, 0.3 }, { 1.02, 0.82 }, { 0.42, 1.08 }, { -0.42, 1.08 }, { -1.02, 0.82 }, { -1.42, 0.3 }, { -1.42, 0 } }
local Y1 = 2.42 -- hier beginnt die Wölbung des Deckels
local SCHARNIER = V(0, 2.24, -1.5)
local SCHLOSS = CF(0, 1.68, 1.44)

local function bauen(b: Truhenkasten.Bau, st: Truhen.Stufe, wahl: Truhenkasten.Wahl)
	local fein, innen = b.fein, wahl.innen == true
	local C = st.farben
	local L, LH, LT = C.licht, C.hell, C.tief
	local KRI = { LH, L, LT, L }
	local STEIN, STAHL, STAHL2, SILBER, HELL, MESSING, SAMT = C.stein, C.stahl, C.stahl2, C.silber, C.blank, C.messing, C.samt
	local klein = fein == 0
	-- im Kleinbild kräftigeres Holz: Auf dunklem Grund soll man sie auch 48 Bildpunkte klein sofort erkennen
	local HOLZ, HOLZ2 = if klein then C.holz:Lerp(L, 0.3) else C.holz, if klein then C.holz2:Lerp(L, 0.36) else C.holz2
	-- Sockel aus Stein mit Stahlrand
	if fein >= 2 then b.platte(4.9, 0.36, 3.6, 0.5, CF(0, 0.18, 0), STEIN, M.Slate) else b.q(4.8, 0.36, 3.5, CF(0, 0.18, 0), STEIN, M.Slate) end
	if fein >= 2 then b.platte(4.62, 0.14, 3.32, 0.46, CF(0, 0.43, 0), SILBER, M.Metal) else b.q(4.5, 0.14, 3.25, CF(0, 0.43, 0), SILBER, M.Metal) end
	-- Körper: Holz, unten eine leuchtende Fuge
	b.q(4.08, 0.07, 2.78, CF(0, 0.535, 0), L, M.Neon, 0.7)
	b.q(3.9, 1.2, 2.6, CF(0, 1.16, 0), HOLZ, M.WoodPlanks)
	-- oberer Rahmen aus Stahl (oben offen, wenn sie aufgehen kann), darauf die leuchtende Fuge zum Deckel
	if not innen then
		b.q(3.98, 0.46, 2.72, CF(0, 1.97, 0), STAHL2, M.Metal)
		b.q(4.04, 0.07, 2.78, CF(0, 2.2, 0), L, M.Neon)
	end
	for _, s in if innen then { -1, 1 } else {} do
		b.q(3.96, 0.46, 0.26, CF(0, 1.97, s * 1.23), STAHL2, M.Metal)
		b.q(0.26, 0.46, 2.6, CF(s * 1.86, 1.97, 0), STAHL2, M.Metal)
		b.q(4.02, 0.07, 0.2, CF(0, 2.2, s * 1.29), L, M.Neon, 1.2)
		b.q(0.2, 0.07, 2.6, CF(s * 1.92, 2.2, 0), L, M.Neon, 1.2)
	end
	-- Pfosten mit Kragen an allen vier Ecken
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local c = CF(x * 1.94, 1.33, z * 1.28)
			b.pfosten(if klein then 0.4 else 0.35, 1.7, c, SILBER, M.Metal, z < 0)
			if not klein and not (wahl.vorn and z < 0) then
				b.z(0.17, 0.42, c * CF(0, -0.68, 0) * STEHT, HELL, M.Metal)
				b.z(0.17, 0.42, c * CF(0, 0.76, 0) * STEHT, HELL, M.Metal)
			end
			if fein >= 3 and z > 0 then
				b.z(0.06, 0.375, c * CF(0, -0.42, 0) * STEHT, L, M.Neon, 0.8)
				b.z(0.06, 0.375, c * CF(0, 0.5, 0) * STEHT, L, M.Neon, 0.8)
				b.kugel(0.075, c * CF(0, -0.1, 0.34), MESSING, M.Metal)
				b.kugel(0.075, c * CF(0, 0.22, 0.34), MESSING, M.Metal)
			end
		end
	end
	-- Vorderseite: zwei Schilde mit glühender Ranke
	for _, s in { -1, 1 } do
		local c = CF(s * 1.02, 1.17, 1.37)
		if klein then
			b.q(0.95, 0.9, 0.1, c, STAHL, M.Metal)
			-- Ranke aus vier Stücken und Stein: Auf „Niedrig“ fällt in der Lobby die Tafel weg, die Ranke steht dann allein auf dem Holz
			local ecken: { Vector3 } = {}
			for i = 0, 4 do
				local w, r = -2.2 + i * 1.35, 0.38 - 0.03 * i
				table.insert(ecken, (c * CF(s * cos(w) * r, sin(w) * r, 0.06)).Position)
			end
			b.gravur(ecken, 0.1, 0.07, 0.05, L)
			b.kugel(0.13, c * CF(0, 0, 0.04), LH, M.Neon)
			continue
		end
		b.schild(1.14, 1.04, 0.08, 0.13, c, SILBER, M.Metal)
		b.schild(1.02, 0.92, 0.12, 0.12, c, STAHL, M.Metal)
		if fein >= 2 then
			for _, i in { -1, 1 } do
				for _, j in { -1, 1 } do
					if fein >= 3 or i * s > 0 then b.kugel(0.06, c * CF(i * 0.51, j * 0.46, 0.02), MESSING, M.Metal) end
				end
			end
			-- Ranke: läuft als Spirale in die Mitte, darin ein runder Stein
			local punkte: { Vector3 } = {}
			local n = 9
			for i = 0, n do
				local u = i / n
				local w = -2.2 + u * 7.6
				local r = 0.42 - 0.25 * u
				table.insert(punkte, (c * CF(s * (cos(w) * r * 1.08), sin(w) * r * 0.92, 0.065)).Position)
			end
			b.gravur(punkte, 0.075, 0.045, 0.04, L)
			b.kugel(0.13, c * CF(0, 0, 0.03), LH, M.Neon)
		else
			-- auf „Niedrig“ dieselbe Ranke aus fünf Stücken
			local punkte: { Vector3 } = {}
			for i = 0, 5 do
				local w, r = -2.2 + i * 1.12, 0.41 - 0.035 * i
				table.insert(punkte, (c * CF(s * (cos(w) * r * 1.08), sin(w) * r * 0.92, 0.065)).Position)
			end
			b.gravur(punkte, 0.085, 0.06, 0.04, L)
			b.kugel(0.13, c * CF(0, 0, 0.03), LH, M.Neon)
		end
	end
	-- Seiten: Tragegriffe
	b.aussen = true
	if fein >= 2 then
		for _, s in { -1, 1 } do
			local c = CF(s * 1.96, 1.2, 0) * W(0, s * PI / 2, 0)
			b.schild(1.1, 0.66, 0.08, 0.1, c, STAHL2, M.Metal)
			for _, i in { -1, 1 } do b.q(0.16, 0.2, 0.3, c * CF(i * 0.36, 0.08, 0.14), HELL, M.Metal) end
			b.z(0.86, 0.075, c * CF(0, 0.08, 0.27), SILBER, M.Metal)
		end
	end
	b.aussen = false
	-- Rückseite: zwei Scharniere und ein Flicken mit Nieten – anders als vorn
	if fein >= 1 and not wahl.vorn then
		for _, s in { -1, 1 } do
			b.q(0.42, 0.95, 0.09, CF(s * 1.02, 1.68, -1.38), SILBER, M.Metal)
			if fein >= 2 then
				b.kugel(0.07, CF(s * 1.02, 1.4, -1.43), MESSING, M.Metal)
				b.kugel(0.07, CF(s * 1.02, 1.8, -1.43), MESSING, M.Metal)
				b.z(0.2, 0.13, CF(SCHARNIER + V(s * 1.02, 0, 0)), HELL, M.Metal)
			end
		end
		if fein >= 3 then
			b.schild(0.86, 0.62, 0.08, 0.08, CF(0, 1.02, -1.33), STAHL2, M.Metal)
			b.z(0.12, 0.2, CF(0, 1.02, -1.33) * VORN, L, M.Neon, 0.6)
			b.z(0.14, 0.15, CF(0, 1.02, -1.33) * VORN, STAHL, M.Metal)
		end
	end
	-- Kristalle an den Ecken
	for _, x in { -1, 1 } do
		for _, z in if klein or (wahl.vorn and fein >= 3) then { 1 } else { -1, 1 } do
			local c = CF(x * 2.14, 1.62, z * 1.46)
			local gross = if klein then 1.35 else 1
			b.kristall((if z > 0 then 1.12 else 0.95) * gross, 0.24 * gross, c * W(z * 0.26, 0, -x * 0.34), KRI)
			if z > 0 and fein >= 2 then b.kristall(0.68, 0.155, c * CF(x * 0.03, -0.05, 0) * W(z * 0.18, 0, -x * 0.98), KRI, 0.8) end
		end
	end
	-- Schatz und Glut im Inneren
	if innen then
		b.q(3.5, 0.06, 2.2, CF(0, 1.79, 0), LH, M.Neon, 1.2)
		b.ei(3.3, 0.96, 2.05, CF(0, 1.84, 0), C.schatz, M.Metal)
		local GOLD = st.gold
		for i = 0, ({ 4, 7, 8 })[fein] or 4 do
			local w, r = i * 2.4, 0.2 + 0.72 * math.sqrt((i + 0.5) / 16)
			local x, z = cos(w) * r, sin(w) * r
			local y = math.sqrt(math.max(0.05, 1 - x * x * 0.9 - z * z * 0.9))
			b.z(0.07, 0.21, CF(x * 1.55, 1.86 + y * 0.46, z * 0.95) * W(z * 0.75, 0, -x * 0.75) * STEHT, GOLD[i % #GOLD + 1], M.Metal)
		end
		for i = 1, if fein >= 3 and not wahl.vorn then 2 elseif fein >= 2 then 1 else 0 do
			local s = if i == 1 then 1 else -1
			local c = CF(s * 0.98, 2.42, -0.28 * s) * W(-0.75, s * 0.4, s * 0.3)
			b.z(0.13, 0.33, c * VORN, SILBER, M.Metal)
			for k = 0, 3 do b.q(0.86, 0.15, 0.11, c * W(0, 0, k * PI / 4), HELL, M.Metal) end
			b.z(0.16, 0.13, c * VORN, STAHL, M.Metal)
		end
		for i, p in { V(-0.3, 2.36, 0.42), V(0.55, 2.34, 0.36) } do
			if fein >= 2 then b.spitze(0.4, 0.3, 0.4, CF(p) * W(0.5, i, 0.2), if i == 2 then { rgb(150, 235, 255), rgb(70, 190, 255), rgb(30, 120, 220), rgb(70, 190, 255) } else KRI, M.Neon, 0.6) end
		end
	end

	-- Schloss: ein Zahnrad aus Stahl mit leuchtendem Schlüsselloch
	b.gruppe = "s"
	local o = SCHLOSS
	if klein then
		b.z(0.24, 0.62, o * VORN, HELL, M.Metal)
		b.z(0.3, 0.48, o * VORN, STAHL, M.Metal)
		b.z(0.36, 0.27, o * VORN, LH, M.Neon)
	else
		for k = 0, if fein >= 2 then 3 else 1 do b.q(1.24, 0.2, 0.15, o * W(0, 0, k * PI / 4 + (if fein >= 2 then PI / 8 else PI / 4)), SILBER, M.Metal) end
		b.z(0.2, 0.53, o * VORN, HELL, M.Metal)
		b.z(0.25, 0.44, o * VORN, L, M.Neon, 1.2)
		b.z(0.29, 0.38, o * VORN, STAHL, M.Metal)
		b.z(0.32, 0.11, o * CF(0, 0.07, 0) * VORN, LH, M.Neon, 1.3)
		b.t(Enum.PartType.Wedge, V(0.32, 0.26, 0.06), o * CF(-0.03, -0.1, 0) * W(0, PI / 2, 0), LH, M.Neon, 1.3)
		b.t(Enum.PartType.Wedge, V(0.32, 0.26, 0.06), o * CF(0.03, -0.1, 0) * W(0, -PI / 2, 0), LH, M.Neon, 1.3)
		if fein >= 3 then
			b.aussen = true -- am Boden liegend sieht man die winzigen Nägel nicht mehr
			for k = 0, 3 do b.kugel(0.05, o * W(0, 0, k * PI / 2 + PI / 4) * CF(0.485, 0, 0.1), MESSING, M.Metal) end
			b.aussen = false
		end
	end
	-- Riegel links und rechts neben dem Schloss
	if fein >= 1 then
		for _, s in { -1, 1 } do
			b.gruppe = if s < 0 then "l" else "r"
			b.q(0.74, 0.15, 0.15, CF(s * 0.78, 1.98, 1.42), HELL, M.Metal)
			b.gruppe = "k"
			b.q(0.15, 0.32, 0.2, CF(s * 1.0, 1.98, 1.42), STAHL, M.Metal)
		end
	end

	-- Deckel
	b.gruppe = "d"
	if fein >= 3 then b.platte(4.16, 0.2, 3.06, 0.3, CF(0, 2.33, 0), SILBER, M.Metal) else b.q(4.12, 0.2, 3.04, CF(0, 2.33, 0), SILBER, M.Metal) end
	b.aussen = true -- von hier bis zur Krone: verschwindet hinter dem offenen Deckel
	b.q(3.92, 0.3, 2.84, CF(0, Y1 + 0.15, 0), HOLZ, M.WoodPlanks)
	b.q(3.92, 0.52, 2.04, CF(0, Y1 + 0.56, 0), HOLZ, M.WoodPlanks)
	b.q(3.92, 0.26, 0.84, CF(0, Y1 + 0.95, 0), HOLZ2, M.WoodPlanks)
	for _, s in { -1, 1 } do
		local dreh = if s > 0 then PI else 0
		b.t(Enum.PartType.Wedge, V(3.92, 0.52, 0.4), CF(0, Y1 + 0.56, s * 1.22) * W(0, dreh, 0), HOLZ2, M.WoodPlanks)
		b.t(Enum.PartType.Wedge, V(3.92, 0.26, 0.6), CF(0, Y1 + 0.95, s * 0.72) * W(0, dreh, 0), HOLZ2, M.WoodPlanks)
	end
	for _, s in { -1, 1 } do
		band(b, s * 1.74, if klein then 0.62 else 0.52, Y1, DECKEL, 0.1, 0.16, SILBER, M.Metal)
		if fein >= 2 then band(b, s * 1.74, 0.1, Y1, DECKEL, 0.135, 0.1, L, M.Neon, 1, if fein >= 3 then 5 else 4, 0.9) end
		if fein >= 2 then band(b, s * 0.8, 0.22, Y1, DECKEL, 0.06, 0.12, if fein >= 3 then HELL else SILBER, M.Metal, 1, if fein >= 3 then 6 else 4) end
		if fein >= 3 then
			b.kugel(0.07, CF(s * 0.8, Y1 + 0.17, 1.49), MESSING, M.Metal)
			b.kugel(0.07, CF(s * 0.8, Y1 + 0.98, 0.76), MESSING, M.Metal)
		end
		if fein >= 2 then
			-- Stirnseiten: gefasster Stein
			local c = CF(s * 1.97, Y1 + 0.42, 0) * W(0, s * PI / 2, 0)
			b.z(0.14, 0.34, c * VORN, HELL, M.Metal)
			b.spitze(0.36, 0.14, 0.36, c * CF(0, 0, 0.06) * W(PI / 2, 0, 0), KRI, M.Neon, 0.8)
		end
		if fein >= 1 and not wahl.vorn then b.q(0.42, 0.62, 0.09, CF(s * 1.02, 2.58, -1.5), SILBER, M.Metal) end
		if fein >= 2 and not wahl.vorn then
			for _, i in { -1, 1 } do b.z(0.13, 0.115, CF(SCHARNIER + V(s * 1.02 + i * 0.17, 0, 0)), SILBER, M.Metal) end
		end
	end
	-- Überwurf vorn: hält den Deckel am Schloss, darauf ein Stein
	if fein >= 1 then
		b.schild(0.64, 0.66, 0.12, 0.09, CF(0, 2.6, 1.55), HELL, M.Metal)
		b.spitze(0.4, 0.17, 0.4, CF(0, 2.64, 1.6) * W(PI / 2, 0, 0) * W(0, PI / 4, 0), KRI, M.Neon)
	end
	-- Kristallkrone auf dem Deckel
	local oben = Y1 + 1.06
	if klein then
		b.kristall(1.5, 0.42, CF(0, oben - 0.1, 0), KRI)
		for _, s in { -1, 1 } do b.kristall(0.95, 0.27, CF(s * 0.42, oben - 0.1, 0) * W(0, 0, -s * 0.5), KRI) end
	else
		b.z(0.16, 0.62, CF(0, oben + 0.07, 0) * STEHT, HELL, M.Metal)
		b.z(0.2, 0.5, CF(0, oben + 0.09, 0) * STEHT, STAHL, M.Metal)
		b.kristall(1.3, 0.31, CF(0, oben + 0.05, 0), KRI)
		for _, s in { -1, 1 } do b.kristall(0.82, 0.2, CF(s * 0.3, oben + 0.05, 0.04) * W(0.1, 0, -s * 0.46), KRI, 0.9) end
		if fein >= 3 then
			b.kristall(0.55, 0.15, CF(0.1, oben + 0.05, 0.28) * W(0.62, 0, -0.12), KRI, 0.8)
			for k = 0, 3 do b.q(0.16, 0.3, 0.12, CF(0, oben + 0.14, 0) * W(0, k * PI / 2 + PI / 4, 0) * CF(0, 0, 0.58) * W(-0.3, 0, 0), HELL, M.Metal) end
		end
	end
	b.aussen = false
	-- Innenseite des Deckels: Samt mit Polstern und leuchtendem Rand
	if innen then
		b.q(3.62, 0.05, 2.5, CF(0, 2.215, 0), L, M.Neon, 0.7)
		b.q(3.46, 0.05, 2.34, CF(0, 2.195, 0), SAMT, M.Leather)
		if fein >= 2 then
			for i = -1, 1 do
				for _, z in { -1, 1 } do b.ei(1.1, 0.2, 1.1, CF(i * 1.13, 2.18, z * 0.57), SAMT:Lerp(WEISS, 0.08), M.Leather) end
			end
			for _, i in { -1, 1 } do b.kugel(0.075, CF(i * 0.565, 2.13, 0), MESSING, M.Metal) end
		end
	end
	b.gruppe = "k"

	if wahl.gesperrt then Truhenkasten.kette(b, 2.3, 1.8, 1.45) end -- Kette quer davor, in der Mitte ein Vorhängeschloss
end

local FORM: Truhenkasten.Form = {
	bauen = bauen,
	scharnier = SCHARNIER, schloss = SCHLOSS, schlossTief = -1.52, mund = V(0, 2.25, 0), fuge = V(0, 2.2, 1.5), kante = Vector2.new(2.2, 1.6),
	bild = { mitte = V(0, 1.02, 0), weit = 14.2, winkel = PI + 0.42, hoch = 3.2 },
	lobby = 1,
}
return FORM
