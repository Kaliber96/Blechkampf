-- Portalbau: was der Server von einem Portal der Lobby hinstellt – den Rahmen: dicke Randsteine und was den Riss offen hält: Stahlträger, Baggerarme oder Winden mit Ketten. Die Bruchkante
-- mit ihrer Glut, die Welt dahinter und alles, was sich bewegt, zeichnet jeder Rechner selbst (client/Portalbild.luau, Portalriss.luau); er findet das Portal am Teil
-- „PortalAnker“ (Attribute Nr und Farbe) und gibt den Randsteinen den Stoff der Spielart.
-- Der Riss steht genau in der Mitte: Man läuft durch ihn hindurch und sieht ihn von allen Seiten. Darum hat auch der Rahmen keine Rückseite – jede Platte
-- steht vorn und hinten gleich weit vor, der Bildschirm hat zwei Gesichter.
-- Sieben Portale stehen immer: höchstens 47 Teile je Portal (die bleiben auch auf „Niedrig“).
-- w: Werkzeug aus Lobby.luau (teil, zyl, schrift, licht) · cf: Mitte des Portals am Boden, −Z zeigt zur Hallenmitte
local PM = require(game:GetService("ReplicatedStorage").Shared.Portalmass)
local PB = {}

local M = Enum.Material
local WALZE, KEIL = Enum.PartType.Cylinder, Enum.PartType.Wedge
local rgb, V = Color3.fromRGB, Vector3.new
local STAHL, DUNKEL, BLANK, STEIN, STEIN2 = rgb(142, 150, 166), rgb(58, 62, 74), rgb(196, 202, 212), rgb(112, 112, 120), rgb(88, 88, 98)
local EISEN, ROST2, GELENK, BLANK2 = rgb(86, 90, 98), rgb(112, 70, 50), rgb(50, 53, 62), rgb(142, 146, 154) -- Gestell: dunkles Eisen, Rost, geölte Bolzen, abgegriffener Stahl
local Z = V(0, 0, 1)
local PI = math.pi

PB.SCHIRM = { 0.8, 29.4, 18.4, 6.9 } -- Mitte x, y, Breite, Höhe des Bildschirms

-- Portale zum Abstimmen: Betritt man die Fläche, zählt das als Stimme für diese Spielart
function PB.bauen(w: any, o: Instance, nr: number, cf: CFrame, farbe: Color3): any
	local teil, zyl, schrift, licht = w.teil, w.zyl, w.schrift, w.licht
	local pos = cf.Position
	local lack = farbe:Lerp(rgb(150, 150, 158), 0.3):Lerp(Color3.new(0, 0, 0), 0.18) -- Lack der Spielart auf den Panzerplatten
	local saat = 700 + nr * 31
	local function z(a: number, b: number): number -- eigener kleiner Zufall: jedes Mal derselbe Bruch
		saat = (saat * 16807) % 2147483647
		return a + (b - a) * (saat % 10007) / 10007
	end
	-- Klotz von a nach b (Raum des Portals): Y läuft von a nach b, breit in der Ebene des Portals, tief nach vorn und hinten
	local function balken(name: string, a: Vector3, b: Vector3, breit: number, tief: number, f: Color3, m: Enum.Material, neben: number?, form: Enum.PartType?, stoff: string?): Part
		local hoch = (b - a).Unit
		local hinten = (Z - hoch * hoch.Z).Unit
		local t = teil(o, name, V(breit, (b - a).Magnitude, tief), cf * CFrame.fromMatrix((a + b) / 2, hoch:Cross(hinten), hoch, hinten) * CFrame.new(neben or 0, 0, 0), f, m, true, form)
		if stoff then t:SetAttribute("Stoff", stoff) end
		return t
	end

	-- Boden: dunkler Grund, darauf die Glut, darüber schwere Platten. Alles höchstens 0,6 hoch: Darüber geht man hinweg
	local rand = zyl(o, "PortalRand", 19, 0.3, pos + V(0, 0.05, 0), DUNKEL, M.Slate)
	zyl(o, "PortalScheibe", 18, 0.3, pos + V(0, 0.08, 0), rgb(16, 16, 20), M.Slate)
	local feld = zyl(o, "PortalFeld", 17.6, 0.1, pos + V(0, 0.22, 0), farbe, M.Neon)
	feld.Transparency = 0.5
	feld:SetAttribute("Nr", nr) -- der Spieler-Teil hängt hier „Passt zu deiner Aufgabe“ an (Einstieg)
	for i = 1, 7 do
		local innen = i <= 2
		local g = if innen then i * PI + 0.35 else (i - 2) * PI / 2.5 + 0.5 + z(-0.05, 0.05)
		local t = teil(o, "PortalPlatte", V(if innen then 5.6 else 7 * z(0.94, 1.03), 0.42, if innen then 4.6 else 3.5 * z(0.94, 1.05)),
			cf * CFrame.Angles(0, g, 0) * CFrame.new(0, 0.32 + z(-0.05, 0.05), if innen then -2.5 else -6.7) * CFrame.Angles(z(-0.02, 0.02), z(-0.1, 0.1), z(-0.02, 0.02)), if i % 3 == 0 then STEIN2 else STEIN, M.Concrete, true)
		t:SetAttribute("Stoff", "BD_BetonFleck")
	end

	-- Randsteine: je Seite vier gewaltige Bruchstücke, jedes anders breit, tief und gekippt. Hier stößt man an
	for _, s in { -1, 1 } do
		for n = 1, 4 do
			local x, y, nx, ny, lang = PM.stueck(s, n * 2 - 1, n * 2 + 1)
			local dick = ({ 3.6, 5.6, 5, 4.6 })[n] * z(0.92, 1.1)
			local tief = ({ 5, 3.9, 4.4, 3.2 })[n] * z(0.92, 1.08)
			local aussen, entlang = V(nx, ny, 0), V(-ny, nx, 0)
			local t: Part
			if n == 1 then
				local weg = dick * 0.5 + 1.1 -- die Scherben der Kante stehen davor
				t = teil(o, "PortalStein", V(dick, lang * 0.96, tief), cf * CFrame.fromMatrix(V(x + nx * weg, math.max(y + ny * weg, 1.6), 0), aussen, entlang) * CFrame.Angles(z(-0.05, 0.05), z(-0.2, 0.2), z(-0.1, 0.06)), STEIN, M.Slate, true)
			else -- eine Spitze, die nach außen ragt: ihre steile Seite liegt mal oben, mal unten
				local hinten = entlang * (if (n + (if s < 0 then 0 else 1)) % 2 == 0 then 1 else -1)
				local weg = dick * 0.5 + 0.7
				t = teil(o, "PortalStein", V(tief, dick, lang * 1.12), cf * CFrame.fromMatrix(V(x + nx * weg, y + ny * weg, 0), aussen:Cross(hinten), aussen, hinten) * CFrame.Angles(z(-0.1, 0.1), z(-0.1, 0.1), z(-0.12, 0.12)), if n % 2 == 0 then STEIN2 else STEIN, M.Slate, true, KEIL)
			end
			t:SetAttribute("Nr", nr)
		end
	end

	-- ---------- Was den Riss offen hält: drei Bauarten, je 24 Teile (Maße in Portalmass) ----------
	-- Rohes Eisen, Rost und Öl; Farbe nur dort, wo Warnlack hingehört („PortalBacke“ – beim Team-Deathmatch färbt der Spieler-Teil sie je Seite)
	local G, K = PM.GREIFER, PM.KLAUE
	-- an einem Glied: i, Anteil t, quer nach außen; Maße quer, entlang, tief
	local function an(name: string, rechts: boolean, i: number, t: number, quer: number, mass: Vector3, f: Color3, m: Enum.Material, stoff: string?, form: Enum.PartType?, dreh: CFrame?): Part
		local lage = PM.amArm(rechts, i, t, quer)
		if form == WALZE then -- Walze am Glied entlang
			lage *= CFrame.Angles(0, 0, PI / 2)
			mass = V(mass.Y, mass.X, mass.Z)
		end
		local p = teil(o, name, mass, cf * lage * (dreh or CFrame.new()), f, m, true, form)
		if stoff then p:SetAttribute("Stoff", stoff) end
		if name == "PortalBacke" then p:SetAttribute("Nr", nr) end
		return p
	end
	local function lang(rechts: boolean, i: number): number
		local l = if rechts then K else G
		return V(l[i + 1][1] - l[i][1], l[i + 1][2] - l[i][2], 0).Magnitude
	end
	-- Bolzen quer durch das Gestell: vorn und hinten steht er gleich weit heraus
	local function gelenk(p: { number }, dick: number)
		teil(o, "PortalGelenk", V(p[4] * 1.12, p[3] * dick, p[3] * dick), cf * CFrame.new(p[1], p[2], 0) * CFrame.Angles(0, PI / 2, 0), GELENK, M.Metal, true, WALZE)
	end
	local art = PM.ART[PM.REIHE[nr]] or "traeger"
	if art == "traeger" then
		-- Doppel-T-Träger: dünner Steg, zwei breite Flansche; am Fuß ist der äußere Flansch gestrichen
		for i = 1, 5 do
			local rechts = i > 3
			local k = if rechts then i - 3 else i
			local q = (if rechts then K else G)[k]
			local l = lang(rechts, k)
			local breit, tief = q[3] * 0.98, q[4]
			an("PortalGlied", rechts, k, 0.5, 0, V(breit * 0.84, l * 1.08, tief * 0.3), EISEN, M.Metal, "BD_Traeger")
			an(if k == 1 then "PortalBacke" else "PortalWange", rechts, k, 0.5, breit * 0.45, V(breit * 0.17, l * 1.1, tief), if k == 1 then lack:Lerp(ROST2, 0.45) else ROST2, if k == 1 then M.Metal else M.CorrodedMetal, "BD_Rostblech")
			an("PortalWange", rechts, k, 0.5, -breit * 0.42, V(breit * 0.17, l * 0.98, tief * 0.92), EISEN, M.Metal, "BD_Traeger")
		end
		for i = 2, 3 do gelenk(G[i], 0.62) end
		gelenk(K[2], 0.62)
		-- Knotenbleche: dreieckige Platten stützen beide Füße nach innen ab
		balken("PortalFuss", V(-9.9, 0.2, 0), V(-11.4, 4.4, 0), 2.2, 3.4, ROST2, M.CorrodedMetal, 0, nil, "BD_Rostblech")
		balken("PortalFuss", V(10, 0.2, 0), V(11.3, 3.8, 0), 2, 3.2, ROST2, M.CorrodedMetal, 0, nil, "BD_Rostblech")
		balken("PortalStange", V(-17.4, 4.6, 0), V(-15.6, 14.6, 0), 0.8, 2.6, EISEN, M.Metal, nil, nil, "BD_Traeger") -- Zugstrebe am Rücken
		gelenk(K[3], 0.7)
	elseif art == "hydraulik" then
		-- Baggerarm: schlanker, dunkler Ausleger, außen ein dicker Zylinder mit blanker Kolbenstange
		for i = 1, 5 do
			local rechts = i > 3
			local k = if rechts then i - 3 else i
			local l = if rechts then K else G
			local q, laenge = l[k], lang(rechts, k)
			local breit, tief = q[3], q[4]
			an("PortalGlied", rechts, k, 0.5, -breit * 0.27, V(breit * 0.5, laenge * 1.06, tief * 0.62), DUNKEL, M.Metal, "BD_Maschine")
			an("PortalZylinder", rechts, k, 0.32, breit * 0.32, V(breit * 0.46, laenge * 0.58, breit * 0.46), if k == 2 then ROST2 else lack:Lerp(EISEN, 0.5), if k == 2 then M.CorrodedMetal else M.Metal, "BD_Rostblech", WALZE)
			an("PortalStange", rechts, k, 0.76, breit * 0.32, V(breit * 0.22, laenge * 0.56, breit * 0.22), BLANK, M.Metal, nil, WALZE)
		end
		for i = 2, 3 do gelenk(G[i], 0.78) end
		gelenk(K[2], 0.78)
		-- Fußkästen mit gestrichener Manschette darüber
		teil(o, "PortalFuss", V(6.4, 2, 6), cf * CFrame.new(-12.6, 1, 0) * CFrame.Angles(0, 0, 0.05), EISEN, M.Metal, true):SetAttribute("Stoff", "BD_Maschine")
		teil(o, "PortalFuss", V(5.8, 1.8, 5.6), cf * CFrame.new(12.7, 0.9, 0) * CFrame.Angles(0, 0, -0.06), EISEN, M.Metal, true):SetAttribute("Stoff", "BD_Maschine")
		an("PortalBacke", false, 1, 0.52, -0.5, V(3.9, 1.5, 4.4), lack, M.Metal, "BD_Rostblech")
		an("PortalBacke", true, 1, 0.52, -0.5, V(3.5, 1.4, 4), lack, M.Metal, "BD_Rostblech")
	else
		-- Winden: Auf schweren Böcken sitzen Trommeln, von dort ziehen Ketten den Rand auseinander. Jedes zweite Kettenglied steht quer
		for _, rechts in { false, true } do
			local q = (if rechts then K else G)[1]
			local t = (if rechts then K else G)[2]
			local v = if rechts then 1 else -1
			an("PortalGlied", rechts, 1, 0.3, 0.1, V(q[3] * 0.98, lang(rechts, 1) * 0.72, q[4] * 0.92), EISEN, M.Metal, "BD_Maschine")
			an("PortalBacke", rechts, 1, 0.42, 0.1, V(q[3] * 1.04, 0.9, q[4] * 0.98), lack, M.Metal, "BD_Rostblech")
			-- Strebe nach innen, unten breit
			teil(o, "PortalFuss", V(q[4] * 0.62, 3.6, 3.2), cf * CFrame.new(v * (q[1] * v - q[3] * 0.5 - 0.7), 1.8, 0) * CFrame.Angles(0, v * PI / 2, 0), ROST2, M.CorrodedMetal, true, KEIL):SetAttribute("Stoff", "BD_Rostblech")
			teil(o, "PortalTrommel", V(t[4] * 0.66, t[3] * 1.12, t[3] * 1.12), cf * CFrame.new(t[1], t[2], 0) * CFrame.Angles(0, PI / 2, 0), ROST2, M.CorrodedMetal, true, WALZE):SetAttribute("Stoff", "BD_Rostblech")
			gelenk(t, 0.5)
		end
		local function kette(rechts: boolean, i: number, n: number, dick: number, von: number)
			local l = lang(rechts, i)
			for k = 1, n do
				local quer = k % 2 == 0
				local t = von + (1 - von) * (k - 0.5) / n
				an("PortalKette", rechts, i, t, 0, V(if quer then dick * 0.42 else dick, l * (1 - von) / n * 1.3, if quer then dick else dick * 0.42), if quer then EISEN else BLANK2, M.Metal, "BD_Rostblech")
			end
		end
		kette(false, 2, 4, 2.6, 0.26)
		kette(false, 3, 4, 2.2, 0)
		kette(true, 2, 4, 2.2, 0.24)
	end
	-- Reißzähne: beißen links oben und rechts in den Rand
	balken("PortalSchnabel", V(-9, 21.6, 0), V(-3.8, 14.8, 0), 2.6, 2.6, BLANK2, M.Metal, 0.1, KEIL)
	balken("PortalSchnabel", V(12.8, 13.9, 0), V(5.6, 10.6, 0), 2.6, 2.8, BLANK2, M.Metal, 0.2, KEIL)

	-- Bildschirm: hängt leicht schief über dem Riss an zwei Masten, dasselbe Bild nach vorn und nach hinten
	local s = PB.SCHIRM
	local lage = cf * CFrame.new(s[1], s[2], 0) * CFrame.Angles(0, 0, 0.03)
	teil(o, "Gehaeuse", V(s[3] + 1.6, s[4] + 1.5, 1.5), lage, STAHL:Lerp(DUNKEL, 0.45), M.Metal):SetAttribute("Stoff", "BD_Blech")
	local bild = teil(o, "Bildschirm", V(s[3], s[4], 1.8), lage, rgb(8, 11, 18), M.SmoothPlastic)
	-- (Die Masten halten Schüsse auf, aber keine Figuren: Sonst klettert man an ihnen auf den Bildschirm)
	balken("Schirmholm", V(-9.6, 18.8, 0), V(-8.3, 25.9, 0), 1.5, 2.3, EISEN, M.Metal, nil, nil, "BD_Traeger").CanCollide = false
	balken("Schirmholm", V(12.6, 12, 0), V(10.1, 26.1, 0), 1.6, 2.3, EISEN, M.Metal, nil, nil, "BD_Traeger").CanCollide = false
	local titel = schrift(bild, "", 100, farbe:Lerp(Color3.new(1, 1, 1), 0.12), 0.5, 0.05)
	local karte = schrift(bild, "", 100, rgb(230, 236, 250), 0.27, 0.54)
	local stimmen = schrift(bild, "", 100, rgb(255, 220, 120), 0.17, 0.8)
	-- hinten hängt dasselbe noch einmal; es liest mit, was vorn geschrieben wird
	local vorn = bild:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui
	local hinten = vorn:Clone()
	hinten.Name, hinten.Face = "Hinten", Enum.NormalId.Back
	hinten.Parent = bild
	local abschrift = {}
	for _, k in hinten:GetChildren() do if k:IsA("TextLabel") then table.insert(abschrift, k) end end
	for i, l in { titel, karte, stimmen } do
		l:GetPropertyChangedSignal("Text"):Connect(function() abschrift[i].Text = l.Text end)
	end
	-- Wer dicht davorsteht, sieht den Bildschirm hoch oben nicht mehr: Dann steht der Name der Spielart mit der Karte neben der Öffnung auf Augenhöhe
	local nah = Instance.new("BillboardGui")
	nah.Name = "Nahschild"
	nah.AutoLocalize = false
	nah.Size = UDim2.fromScale(7.4, 2.5)
	nah.StudsOffset = V(0, 0, 4)
	nah.LightInfluence, nah.MaxDistance, nah.AlwaysOnTop = 0, 26, false
	local platte = Instance.new("Frame")
	platte.BackgroundColor3, platte.BackgroundTransparency, platte.BorderSizePixel = rgb(10, 12, 18), 0.25, 0
	platte.Size = UDim2.fromScale(1, 1)
	platte.Parent = nah
	for i, l in { titel, karte } do
		local n = l:Clone()
		n.Position, n.Size = UDim2.fromScale(0.05, if i == 1 then 0.06 else 0.6), UDim2.fromScale(0.9, if i == 1 then 0.54 else 0.34)
		n.Parent = nah
		l:GetPropertyChangedSignal("Text"):Connect(function() n.Text = l.Text end)
	end

	-- daran erkennt der Rechner des Spielers das Portal (über 3,2 groß: Kleineres räumt „Niedrig“ weg)
	local anker = teil(o, "PortalAnker", V(4, 0.2, 4), cf, farbe, M.SmoothPlastic, false)
	anker.Transparency = 1
	anker:SetAttribute("Nr", nr)
	anker:SetAttribute("Farbe", farbe)
	local oben = Instance.new("Attachment") -- das einzige feste Licht hängt mitten im Riss (der Spieler-Teil regelt es mit der Nähe)
	oben.Name, oben.Position = "PortalLichtpunkt", V(0, 8, 0)
	oben.Parent = anker
	local seite = Instance.new("Attachment")
	seite.Name, seite.Position = "Nahpunkt", V(10.6, 7, 0)
	seite.Parent = anker
	nah.Adornee = seite
	nah.Parent = anker
	licht(oben, farbe, 34, 1.6)
	return { titel = titel, karte = karte, stimmen = stimmen, feld = feld, rand = rand }
end

return PB
