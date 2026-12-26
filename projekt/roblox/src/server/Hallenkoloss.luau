--!strict
-- Hallenkoloss (25.12.): das Mittelstück der Lobby. Ein halb fertiger Kriegskoloss aus Schrott steht breitbeinig hinter dem Startplatz und schaut über die
-- Spieler hinweg zu den Portalen (Norden). Ein Arm fehlt noch: Er hängt nebenan am Kran, auf dem Gerüst wird geschweißt. Zwischen den Beinen läuft man
-- hindurch zu den Geräten. In dieser Datei ist vorn +Z; gedreht wird erst ganz am Schluss. Rund 57 Studs hoch. Der hängende Arm und die Kolben bewegen sich nur auf dem eigenen Rechner (client/Leben.luau).
local RS = game:GetService("ReplicatedStorage")
local Bau = require(RS.Shared.Bau)
local HM = require(RS.Shared.Hallenmass)
local W = require(script.Parent.Hallenzeug)

local K = {}
local M = Enum.Material
local V = Vector3.new
local F, S = W.F, W.S
local PI = math.pi
local kasten, walze, liegend, keil, rohr = W.kasten, W.walze, W.liegend, W.keil, W.rohr
K.BEIN = 9.4 -- so weit stehen die Beine von der Mitte
local OLIV, OLIV2, ROST = F.oliv, W.dunkler(F.oliv, 0.38), F.rost

-- Nieten in einer Reihe (nur nah zu sehen, auf „Niedrig“ weg)
local function nieten(b: CFrame, n: number, x0: number, x1: number, y: number, z: number, d: number)
	for i = 0, n - 1 do W.neu("Feinheit", W.WALZE, V(0.3, d, d), b * CFrame.new(x0 + (x1 - x0) * i / (n - 1), y, z) * CFrame.Angles(0, PI / 2, 0), F.stahl, M.Metal) end
end

local function bein(null: CFrame, s: number)
	local b = null * CFrame.new(s * K.BEIN, 0, 0) * CFrame.Angles(0, s * 0.14, 0)
	-- Fuß: Sohle, Rist, Kappe, drei Krallen, Ferse
	kasten(b, 8.6, 1.2, 12.6, 0, 0.6, 0.6, F.dunkel, M.Metal, S.riffel)
	kasten(b, 7.4, 2.6, 7.4, 0, 2.4, -0.9, OLIV, M.Metal, S.rost)
	keil(b, 7.4, 2.6, 4, 0, 2.4, 4.8, OLIV, M.Metal, S.rost, false, 0, PI)
	for i = -1, 1 do keil(b, 1.9, 1.7, 3.4, i * 2.7, 1.1, 8.2, F.stahl, M.Metal, S.maschine, false, 0, PI + i * -0.12) end
	keil(b, 5, 3, 2.4, 0, 2.6, -5.7, OLIV2, M.Metal, S.blech, false, 0, 0)
	liegend(b, "x", 8.2, 4, 0, 4.9, -0.4, F.stahl, M.Metal, S.maschine)
	liegend(b, "x", 8.9, 2, 0, 4.9, -0.4, F.dunkel, M.Metal)
	-- Unterschenkel: Kern, schräge Schienbeinplatte in zwei Lagen, Wadenkolben
	kasten(b, 4.8, 11, 5, 0, 11, -0.6, F.blech2, M.Metal, S.maschine)
	kasten(b, 6.6, 8.6, 1.3, 0, 11.2, 2.7, OLIV, M.Metal, S.rost, false, -0.09)
	kasten(b, 4.4, 5.6, 0.7, 0, 11.6, 3.6, OLIV2, M.Metal, S.blech, false, -0.09)
	for _, q in { -1, 1 } do
		kasten(b, 0.9, 8, 5.4, q * 3, 11, -0.4, OLIV, M.Metal, S.rost, false, nil, nil, q * 0.05)
		walze(b, 6.4, 1.5, q * 1.7, 9.2, -3.9, F.dunkel, M.Metal)
		walze(b, 6, 0.8, q * 1.7, 14.4, -3.9, F.stahl, M.Metal)
	end
	kasten(b, 6.7, 0.9, 0.5, 0, 7.7, 3.6, W.dunkler(F.gelb, 0.1), M.Metal)
	nieten(b, 4, -2.6, 2.6, 15.1, 3, 0.5)
	-- Knie: Achse mit Deckeln und gespaltener Kappe
	liegend(b, "x", 7.4, 5, 0, 18, -0.4, F.stahl, M.Metal, S.maschine)
	for _, q in { -1, 1 } do liegend(b, "x", 0.7, 3.2, q * 4, 18, -0.4, ROST, M.CorrodedMetal, S.rost) end
	kasten(b, 4.6, 4, 1.6, 0, 18.6, 2.4, OLIV, M.Metal, S.rost, false, 0.16)
	keil(b, 4.6, 2.2, 1.6, 0, 15.6, 2.5, OLIV2, M.Metal, nil, false, PI, 0)
	kasten(b, 2.6, 0.5, 0.3, 0, 18.9, 3.3, F.glut, M.Neon)
	-- Oberschenkel, leicht nach innen geneigt
	local o = b * CFrame.new(-s * 0.9, 23.6, -0.4) * CFrame.Angles(0, 0, s * 0.12)
	kasten(o, 5, 9.4, 5.4, 0, 0, 0, F.blech2, M.Metal, S.maschine)
	kasten(o, 1.2, 8.6, 7.2, s * 3.1, 0.3, 0, OLIV, M.Metal, S.rost, false, nil, nil, s * 0.05)
	kasten(o, 0.6, 5, 5, s * 3.9, 0.6, 0, OLIV2, M.Metal, S.blech, false, nil, nil, s * 0.05)
	kasten(o, 5.4, 6.4, 1.2, 0, 0.6, 3, OLIV, M.Metal, S.rost, false, 0.06)
	walze(o, 7, 1.4, 0, 0, -3.5, F.dunkel, M.Metal)
	-- Hüfte
	liegend(b, "x", 4.6, 6.6, -s * 1.8, 28.6, -0.4, F.stahl, M.Metal, S.maschine)
	liegend(b, "x", 0.9, 4.2, s * 0.9, 28.6, -0.4, ROST, M.CorrodedMetal, S.rost)
end

local function rumpf(null: CFrame)
	-- Becken mit Namensschild, Schürze aus Ketten und Blech
	kasten(null, 13, 4.6, 8, 0, 28.8, -0.4, F.blech2, M.Metal, S.maschine)
	kasten(null, 15.4, 3.6, 1, 0, 28.6, 4.4, OLIV, M.Metal, S.rost)
	keil(null, 6, 3, 1.2, 0, 25.6, 4.1, OLIV2, M.Metal, S.blech, false, PI, 0)
	-- Taille: Säule mit sechs Kolben und Kabelbündel
	walze(null, 5, 7.6, 0, 33, -0.4, F.dunkel, M.Metal, S.maschine)
	for i = 0, 5 do
		local w = i * PI / 3 + PI / 6
		walze(null, 5, 1.1, math.sin(w) * 5, 33, math.cos(w) * 4.4 - 0.4, if i % 2 == 0 then F.stahl else F.rost2, M.Metal, nil, false, "Fassade")
	end
	-- Bauch, Brust, Rücken
	kasten(null, 14, 4.4, 9.4, 0, 37, -0.4, F.blech2, M.Metal, S.maschine)
	for i = 0, 2 do kasten(null, 8, 0.7, 1.4, 0, 35.8 + i * 1.3, 4.6, F.dunkel, M.Metal, nil, false, 0.35) end
	for _, q in { -1, 1 } do kasten(null, 3.4, 4.8, 2, q * 5.8, 37, 4.4, OLIV2, M.Metal, S.blech, false, nil, q * 0.3, nil, "Fassade") end
	kasten(null, 21, 10.4, 11, 0, 44.2, -0.9, F.blech2, M.Metal, S.platten)
	for _, q in { -1, 1 } do
		-- Brustpanzer: je zwei schräge Platten, außen eine Lage tiefer, darauf ein geschweißtes Flickblech
		kasten(null, 8.2, 9.6, 1.8, q * 7, 44.4, 5.1, OLIV, M.Metal, S.rost, false, -0.06, q * 0.24)
		keil(null, 7, 3, 1.8, q * 7.2, 38.4, 4.7, OLIV, M.Metal, S.rost, false, PI, 0)
		kasten(null, 4.2, 3.4, 0.5, q * 7.8, 46 + q, 6.1, if q > 0 then ROST else F.blech, M.CorrodedMetal, S.rost, false, -0.06, q * 0.24, q * 0.12)
		kasten(null, 6.6, 1.5, 9, q * 7, 50.2, -0.6, OLIV2, M.Metal, S.blech, false, nil, nil, q * -0.14)
		-- Auspuffrohre auf dem Rücken
		walze(null, 13, 2.6, q * 5.6, 50.4, -7.8, F.rost2, M.CorrodedMetal, S.rost)
		walze(null, 1.4, 3.4, q * 5.6, 56.6, -7.8, F.dunkel, M.Metal, nil, false, "Auspuff")
		walze(null, 3, 3.6, q * 5.6, 44.4, -7.8, F.stahl, M.Metal, S.maschine)
	end
	kasten(null, 9, 8, 3, 0, 43.6, -7.6, OLIV2, M.Metal, S.blech)
	-- Reaktor in der Brust: Kranz aus zwölf Klammern um eine glühende Kammer
	liegend(null, "z", 2.4, 8.2, 0, 44.6, 5.2, F.dunkel, M.Metal, S.maschine)
	local kern = liegend(null, "z", 2.6, 4.8, 0, 44.6, 5.3, F.glut, M.Neon, nil, false, "Reaktor")
	W.licht(kern, Color3.fromRGB(255, 150, 72), 60, 1.8)
	kern:SetAttribute("Klang", "holo") -- hört client/Effekthalle.luau
	liegend(null, "z", 2.75, 2, 0, 44.6, 5.3, Color3.fromRGB(255, 226, 168), M.Neon)
	for i = 0, 11 do
		local w = i * PI / 6
		W.neu("Detail", nil, V(1, 1.9, 0.9), null * CFrame.new(math.sin(w) * 3.3, 44.6 + math.cos(w) * 3.3, 6.5) * CFrame.Angles(0, 0, -w), if i % 3 == 0 then ROST else F.stahl, M.Metal)
	end
	-- Hals und Kopf: tief zwischen den Schultern, schräge Brauen, schmaler Sehschlitz, Kiefer mit Zähnen
	walze(null, 3, 5, 0, 50.6, 0, F.dunkel, M.Metal, S.maschine)
	local k = null * CFrame.new(0, 54, 0.8) * CFrame.Angles(0.12, 0.1, 0)
	kasten(k, 6.6, 4.8, 6.6, 0, 0, 0, OLIV, M.Metal, S.rost)
	keil(k, 6.6, 1.8, 6.6, 0, 3.3, 0, OLIV2, M.Metal, S.blech, false, 0, PI)
	kasten(k, 5.6, 1.5, 0.7, 0, 0.5, 3.2, F.schwarz, M.Metal)
	for _, q in { -1, 1 } do
		kasten(k, 2, 0.6, 0.4, q * 1.5, 0.4, 3.6, F.glut, M.Neon, nil, false, nil, nil, q * 0.2)
		kasten(k, 3.6, 0.8, 1.6, q * 1.6, 1.5, 3.4, OLIV2, M.Metal, nil, false, nil, nil, q * 0.28)
		kasten(k, 1, 4, 4.4, q * 3.7, -0.8, 0.6, F.blech2, M.Metal, S.maschine, false, nil, q * -0.1, nil, "Fassade")
		walze(k, 3.6, 0.5, q * 3.9, 3.4, -1.6, F.stahl, M.Metal)
	end
	kasten(k, 5, 1.8, 4.2, 0, -2.9, 1.6, F.stahl, M.Metal, S.maschine, false, 0.1)
	for i = 0, 4 do keil(k, 0.6, 1, 0.6, -1.8 + i * 0.9, -1.7, 3.5, F.kreide, M.Metal, nil, false, 0, PI) end
	-- Kabel zwischen Hals, Brust und Rücken
	for i = -2, 2 do W.kabel((null * CFrame.new(i * 1.5, 51.4, 2)).Position, (null * CFrame.new(i * 2.7, 49.2, 4.6)).Position, 0.5, 2, 0.5, if i % 2 == 0 then F.gummi else ROST, "Feinheit") end
end

-- Oberarm, Unterarm und Klaue unterhalb eines Schultergelenks in b (Achse nach unten)
local function arm(b: CFrame, beuge: number)
	liegend(b, "x", 5.4, 5.6, 0, 0, 0, F.stahl, M.Metal, S.maschine)
	kasten(b, 4.2, 8, 4.6, 0, -5.4, 0, F.blech2, M.Metal, S.maschine)
	kasten(b, 5.2, 5.6, 5.6, 0, -4.6, 0, OLIV, M.Metal, S.rost)
	liegend(b, "x", 5.8, 3.8, 0, -10.6, 0, F.stahl, M.Metal, S.maschine)
	local u = b * CFrame.new(0, -10.6, 0) * CFrame.Angles(beuge, 0, 0)
	kasten(u, 4.4, 9.4, 4.8, 0, -6, 0, F.blech2, M.Metal, S.maschine)
	kasten(u, 6, 7.4, 6, 0, -6.4, 0, OLIV, M.Metal, S.rost)
	kasten(u, 6.3, 0.9, 6.3, 0, -9, 0, W.dunkler(F.gelb, 0.1), M.Metal)
	for _, q in { -1, 1 } do walze(u, 8, 0.9, q * 3.4, -5.4, -1.6, F.stahl, M.Metal, nil, false, "Fassade") end
	-- Klaue: Handplatte, drei Finger, Daumen
	kasten(u, 5, 2.4, 4.6, 0, -11.9, 0, F.dunkel, M.Metal, S.maschine)
	for i = -1, 1 do
		kasten(u, 1.4, 3.4, 1.7, i * 1.7, -14.2, 1.5, F.stahl, M.Metal, nil, false, -0.3)
		keil(u, 1.3, 1.6, 3.4, i * 1.7, -16.8, 1.6, F.blech2, M.Metal, nil, false, -PI / 2, 0)
	end
	kasten(u, 1.7, 3.6, 1.6, 0, -14, -2, F.stahl, M.Metal, nil, false, 0.35)
end

local function schultern(null: CFrame)
	for _, s in { -1, 1 } do
		local b = null * CFrame.new(s * 12.6, 46.4, -0.6)
		liegend(b, "x", 5, 6.6, 0, 0, 0, F.stahl, M.Metal, S.maschine)
		if s > 0 then
			-- Schulterpanzer in drei Lagen mit Sporn
			kasten(b, 8.6, 2.2, 10.4, 3, 4, 0, OLIV, M.Metal, S.rost, false, nil, nil, -0.26)
			kasten(b, 7, 1.6, 8.6, 2.6, 5.6, 0, OLIV2, M.Metal, S.blech, false, nil, nil, -0.26)
			kasten(b, 1.8, 6, 9.8, 6.8, 0.8, 0, OLIV, M.Metal, S.rost, false, nil, nil, 0.14)
			for i = -1, 1 do keil(b, 1.2, 1.5, 3.8, 6.4, 4.6, i * 3.2, F.stahl, M.Metal, nil, false, 0, -PI / 2) end
			nieten(b * CFrame.new(7.9, 0, 0) * CFrame.Angles(0, PI / 2, 0), 5, -3.8, 3.8, 1.2, 0, 0.6)
			arm(b * CFrame.new(3.8, -1.4, 0) * CFrame.Angles(0, 0, 0.07), -0.55)
		else
			-- offener Stumpf: Lagerring, abgerissene Kabel
			liegend(b, "x", 1.4, 8, -2.4, 0, 0, F.dunkel, M.Metal, S.maschine)
			liegend(b, "x", 1.8, 4.4, -2.6, 0, 0, ROST, M.CorrodedMetal, S.rost)
			for i = 0, 6 do
				local w = i * 2 * PI / 7
				local a = (b * CFrame.new(-3.3, math.cos(w) * 1.5, math.sin(w) * 1.5)).Position
				W.kabel(a, a + null:VectorToWorldSpace(V(-1.5 - (i % 3), -4.5 - (i % 4) * 1.6, math.sin(w) * 1.5)), -0.7, 2, 0.45, ({ F.gummi, F.rot, F.gelb })[1 + i % 3], "Feinheit")
			end
		end
	end
end

-- Kran: Brücke auf der Kranbahn (Hallenbau.dach), daran an Ketten der zweite Arm. Er schwingt leise („pendel“)
local function kran(null: CFrame, leben: Instance)
	kasten(null, 46, 3, 3.4, -4, 71, 0, F.gelb, M.Metal, S.rost, false, nil, nil, nil, "Kranbruecke")
	for _, x in { -9, 9 } do kasten(null, 4.4, 2.4, 6.4, x, 70.4, 0, F.dunkel, M.Metal, S.maschine) end
	kasten(null, 6, 4, 5.4, -21, 73.4, 0, F.blech2, M.Metal, S.maschine)
	local alt = W.ziel()
	local m = W.lebend(leben, "pendel", 0.62)
	W.beginn(m, W.mitte)
	local dreh = kasten(null, 1, 1, 1, -21, 69, 0, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Nabe")
	dreh.Transparency = 1
	for _, q in { -1, 1 } do rohr((null * CFrame.new(-21 + q * 0.7, 69.4, 0)).Position, (null * CFrame.new(-21 + q * 1.9, 49, 0)).Position, 0.45, F.stahl, M.Metal) end
	kasten(null, 7, 1.6, 2, -21, 48.6, 0, F.gelb, M.Metal, S.rost)
	for _, q in { -1, 1 } do rohr((null * CFrame.new(-21 + q * 3, 48.6, 0)).Position, (null * CFrame.new(-21 + q * 2.6, 44.6, 0)).Position, 0.45, F.stahl, M.Metal) end
	arm(null * CFrame.new(-21, 43.6, 0) * CFrame.Angles(0, 0.5, 0.05), -0.12)
	W.beginn(alt, W.mitte)
end

local function geruest(null: CFrame)
	-- drei Ebenen hinter dem offenen Stumpf
	local g = null * CFrame.new(-15.4, 0, -10.4)
	for _, x in { -3.6, 3.6 } do
		for _, z in { -2.6, 2.6 } do
			walze(g, 43, 0.6, x, 21.5, z, F.gelb, M.Metal)
			kasten(g, 1.4, 0.4, 1.4, x, 0.3, z, F.dunkel, M.Metal)
		end
	end
	for i, y in { 13, 26, 39.6 } do
		kasten(g, 8.4, 0.5, 6.4, 0, y, 0, F.holz, M.WoodPlanks, S.holz)
		for _, z in { -2.9, 2.9 } do
			if i < 3 or z < 0 then rohr((g * CFrame.new(-3.6, y + 3.4, z)).Position, (g * CFrame.new(3.6, y + 3.4, z)).Position, 0.4, F.stahl, M.Metal, nil, false, "Fassade") end
		end
		local s = if i % 2 == 0 then 1 else -1
		rohr((g * CFrame.new(-3.6 * s, y - 12.4, -2.9)).Position, (g * CFrame.new(3.6 * s, y - 0.6, -2.9)).Position, 0.4, F.stahl, M.Metal, nil, false, "Fassade")
		rohr((g * CFrame.new(-3.9, y - 12.4, -2.6 * s)).Position, (g * CFrame.new(-3.9, y - 0.6, 2.6 * s)).Position, 0.4, F.stahl, M.Metal, nil, false, "Fassade")
	end
	-- Leiter an der Außenseite: Holme und Sprossen
	for _, x in { -1, 1 } do rohr((g * CFrame.new(x, 3, -3.5)).Position, (g * CFrame.new(x, 42, -3.5)).Position, 0.3, F.stahl, M.Metal, nil, false, "Fassade") end
	for i = 0, 12 do kasten(g, 2, 0.2, 0.2, 0, 4 + i * 3, -3.5, F.stahl, M.Metal, nil, false, nil, nil, nil, "Feinheit") end
	-- Schweißer oben, Werkzeugkiste, Baulampe
	pcall(function()
		local f = Bau.roboter({ name = "Statue", farbe = Color3.fromRGB(206, 150, 52), akzent = F.warm, hut = 2, mass = 1, schlicht = true })
		local hum = f:FindFirstChildOfClass("Humanoid")
		if hum then hum:Destroy() end
		f:PivotTo(g * CFrame.new(0.4, 39.85 + 2.3, 0.7) * CFrame.Angles(0, PI - 0.2, 0))
		for _, t in f:GetDescendants() do
			if t:IsA("BasePart") then t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = true, false, false, false, false end
		end
		f.Name = "Statue"
		f.Parent = W.ziel()
	end)
	kasten(g, 2.4, 1.3, 1.3, -2.4, 40.5, -1.4, F.rot, M.Metal, S.rost)
	local naht = kasten(null, 0.5, 0.5, 0.5, -15.6, 44, -5.2, Color3.fromRGB(255, 240, 206), M.Neon, nil, false, nil, nil, nil, "Schweissnaht")
	local e = Instance.new("ParticleEmitter")
	e.Name = "Treiben"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 236, 170), Color3.fromRGB(255, 120, 36))
	e.LightEmission = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.34), NumberSequenceKeypoint.new(1, 0) })
	e.Rate, e.Lifetime, e.Speed = 26, NumberRange.new(0.9, 1.9), NumberRange.new(5, 13)
	e.Acceleration = V(0, -30, 0)
	e.SpreadAngle = Vector2.new(70, 70)
	e.Parent = naht
end

-- Auf der Platte: Stromaggregat mit Kabeln zu den Füßen, Kisten, Werkzeugwagen, liegende Ersatzkralle
local function baustelle(null: CFrame, leben: Instance)
	local a = null * CFrame.new(12.6, 0, -11.4) * CFrame.Angles(0, -0.7, 0)
	kasten(a, 7, 4.2, 4, 0, 2.5, 0, F.gelb, M.Metal, S.rost)
	kasten(a, 7.4, 0.6, 4.4, 0, 0.4, 0, F.dunkel, M.Metal)
	kasten(a, 7.2, 0.5, 4.2, 0, 4.8, 0, F.dunkel, M.Metal, S.maschine)
	for i = 0, 4 do kasten(a, 2.8, 0.24, 0.3, -1.6, 1.6 + i * 0.5, 2.05, F.dunkel, M.Metal, nil, false, 0.4, nil, nil, "Feinheit") end
	kasten(a, 1.8, 1.4, 0.16, 2, 3, 2.05, F.schwarz, M.SmoothPlastic)
	kasten(a, 0.4, 0.4, 0.2, 1.6, 3.3, 2.12, F.gruen, M.Neon)
	kasten(a, 0.4, 0.4, 0.2, 2.4, 3.3, 2.12, F.warm, M.Neon)
	walze(a, 2.6, 0.9, -2.6, 6.2, -1, F.rost2, M.CorrodedMetal)
	W.kabel((a * CFrame.new(-3, 1, 1.8)).Position, (null * CFrame.new(10.4, 5, -4)).Position, 1.6, 5, 0.6, F.gummi, "Fassade")
	W.kabel((a * CFrame.new(-3.4, 1.4, 0.8)).Position, (null * CFrame.new(-8, 5, -4)).Position, 1.9, 6, 0.6, F.gummi, "Fassade")
	for i, k in { { -5.6, -14.4, 0.2, 3.2 }, { -2, -15.6, -0.3, 2.6 }, { 4.2, -16, 0.5, 2.8 } } do
		local q = null * CFrame.new(k[1], 0, k[2]) * CFrame.Angles(0, k[3], 0)
		kasten(q, k[4], k[4], k[4], 0, k[4] / 2, 0, if i == 2 then F.blech2 else F.holz, if i == 2 then M.Metal else M.WoodPlanks, if i == 2 then S.platten else S.holz)
		for _, y in { 0.22, 0.78 } do kasten(q, k[4] + 0.12, 0.3, k[4] + 0.12, 0, k[4] * y, 0, F.dunkel, M.Metal, nil, false, nil, nil, nil, "Fassade") end
	end
	-- Prüfstand vorn an jedem Fuß: ein Kolben pumpt („kolben“)
	for _, s in { -1, 1 } do
		local p = null * CFrame.new(s * 16, 0, 2)
		kasten(p, 3, 1.6, 3.4, 0, 0.8, 0, F.blech2, M.Metal, S.maschine)
		walze(p, 4, 1.9, 0, 3.4, 0, F.rost2, M.CorrodedMetal, S.rost)
		local alt = W.ziel()
		W.beginn(W.lebend(leben, "kolben", 1.1 + s * 0.2), W.mitte)
		walze(p, 4, 1, 0, 5.6, 0, F.stahl, M.Metal)
		walze(p, 0.8, 2.3, 0, 7.8, 0, F.dunkel, M.Metal)
		W.beginn(alt, W.mitte)
	end
end

-- o: hier hinein kommen die Teile, leben: der Ordner für alles, was sich bewegt
function K.bauen(o: Instance, leben: Instance, mitte: Vector3)
	W.beginn(o, mitte)
	local null = CFrame.new(mitte + HM.KOLOSS) * CFrame.Angles(0, PI, 0) -- schaut nach Norden
	for _, s in { -1, 1 } do bein(null, s) end
	rumpf(null)
	schultern(null)
	kran(null, leben)
	geruest(null)
	baustelle(null, leben)
	W.ausduennen(o, 5)
end

return K
