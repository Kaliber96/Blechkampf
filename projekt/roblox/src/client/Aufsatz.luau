--!strict
-- Klassik: Man sieht den anderen Robotern an, welche Fähigkeiten sie haben – Raketendüsen an den Stiefeln, Stacheln, Flügel, Bombe auf dem Rücken.
-- Der Server schreibt sie als Merkmal „Ups“ an die Figur („boots2,thorns1“); gebaut wird nur auf dem eigenen Rechner. Alles ist Zierde: Kugeln gehen
-- hindurch (CanQuery aus), die Trefferzonen bleiben, wie sie sind. Eigene Figur: nichts (man sieht sie nicht).
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local KP = require(RS.Shared.KlPerks)
local Leistung = require(script.Parent.Leistung)

local A = {}
local C = Color3.fromRGB
local ROT, GRUEN, AKZENT, CYAN, GOLD, ORANGE = C(232, 70, 58), C(84, 220, 104), C(255, 200, 60), C(60, 232, 255), C(226, 168, 58), C(255, 134, 34)
local STAHL, HELL, DUNKEL, SCHWARZ, WEISS, EIS = C(150, 162, 186), C(206, 216, 232), C(62, 71, 94), C(28, 31, 42), C(244, 247, 255), C(150, 226, 255)
local NEON, METALL, GLATT = Enum.Material.Neon, Enum.Material.Metal, Enum.Material.SmoothPlastic

-- Baut an ein Roboterteil an: q Quader, k Kugel, z Walze (Achse x), w Keil. Maße und Lage in Studs bei Größe 1, vom Mittelpunkt des Teils aus;
-- vorn ist −z, hinten +z. dreh in Grad.
type Dreh = { number }?
type Werkzeug = (an: string, form: string, groesse: Vector3, ort: Vector3, farbe: Color3, mat: Enum.Material?, dreh: Dreh, durch: number?) -> ()
local V = Vector3.new
local HOCH, VORN = { 0, 0, 90 }, { 0, 90, 0 } -- Walze stehend bzw. nach vorn zeigend

type Art = { platz: string, f: (Werkzeug) -> () }
-- Reihenfolge = Wichtigkeit; je Platz am Körper nur eins
local LISTE: { { id: string, a: Art } } = {}
local function neu(id: string, platz: string, f: (Werkzeug) -> ()) table.insert(LISTE, { id = id, a = { platz = platz, f = f } }) end

neu("shield", "huelle", function(b) -- Kugel um die Figur, solange das Schild geladen ist
	b("Bauch", "k", V(5.6, 5.6, 5.6), V(0, 0, 0), CYAN, Enum.Material.ForceField, nil, 0.35)
end)
-- Kombos (KlPerks.KOMBOS): glühende Klammern um den Rumpf und je ein Streifen auf den Schultern, in der Farbe der Kombo. Zwei Kombos: die erste zählt
for _, c in KP.KOMBOS do
	neu("k_" .. c.id, "kombo", function(b)
		for _, s in { -1, 1 } do
			b("Bauch", "q", V(0.13, 1.05, 0.13), V(0.92 * s, 0.35, -1.42), c.farbe, NEON, { 0, 0, 24 * s })
			b("Bauch", "q", V(0.55, 0.13, 0.13), V(0.86 * s, -0.12, -1.42), c.farbe, NEON, { 0, 0, -14 * s })
			b(if s < 0 then "SchulterL" else "SchulterR", "q", V(0.12, 0.14, 1.05), V(0.34 * s, 0.5, 0), c.farbe, NEON, { 0, 0, -20 * s })
		end
	end)
end
neu("boots", "fuss", function(b)
	for _, st in { "StiefelL", "StiefelR" } do
		b(st, "z", V(0.8, 0.42, 0.42), V(0, 0.22, 0.62), HELL, METALL, HOCH)
		b(st, "k", V(0.42, 0.42, 0.42), V(0, 0.64, 0.62), ROT, METALL)
		b(st, "k", V(0.44, 0.44, 0.44), V(0, -0.26, 0.64), ORANGE, NEON)
		b(st, "k", V(0.28, 0.28, 0.28), V(0, -0.5, 0.68), AKZENT, NEON)
	end
end)
neu("phoenix", "ruecken", function(b)
	for _, s in { -1, 1 } do
		for i, f in { ROT, ORANGE, AKZENT } do b("Bauch", "q", V(0.42, 2.3 - 0.35 * i, 0.12), V((0.7 + 0.5 * i) * s, 0.75 + 0.2 * i, 1.35), f, NEON, { 0, 0, -(28 + 13 * i) * s }) end
	end
end)
neu("thorns", "schulter", function(b)
	for _, s in { -1, 1 } do
		local an = if s < 0 then "SchulterL" else "SchulterR"
		for i = -1, 1 do
			b(an, "q", V(0.34, 0.34, 0.34), V(0.36 * s, 0.5, 0.36 * i), STAHL, METALL, { 0, 45, -34 * s })
			b(an, "q", V(0.18, 0.6, 0.18), V(0.56 * s, 0.8, 0.42 * i), HELL, METALL, { 22 * i, 0, -34 * s })
		end
	end
end)
neu("dbomb", "ruecken", function(b)
	b("Bauch", "k", V(1.5, 1.5, 1.5), V(0, 0.4, 1.75), SCHWARZ, GLATT)
	b("Bauch", "z", V(0.3, 0.55, 0.55), V(0, 1.2, 1.75), DUNKEL, METALL, HOCH)
	b("Bauch", "q", V(0.1, 0.45, 0.1), V(0.1, 1.5, 1.75), C(150, 98, 58), GLATT, { 0, 0, -24 })
	b("Bauch", "k", V(0.32, 0.32, 0.32), V(0.2, 1.76, 1.75), ORANGE, NEON)
end)
neu("knock", "hand", function(b)
	for _, h in { "HandL" } do
		b(h, "k", V(1.15, 1.15, 1.15), V(0, 0, -0.12), ROT, GLATT)
		b(h, "z", V(0.22, 0.95, 0.95), V(0, 0, 0.42), WEISS, GLATT, VORN)
	end
end)
neu("leech", "ruecken", function(b)
	for _, s in { -1, 1 } do
		b("Bauch", "q", V(1.8, 0.16, 0.12), V(1.35 * s, 1.35, 1.35), SCHWARZ, GLATT, { 0, 0, 26 * s })
		for i = 0, 2 do b("Bauch", "q", V(0.55, 1.3 - 0.3 * i, 0.07), V((0.85 + 0.55 * i) * s, 0.65 + 0.32 * i, 1.35), C(120, 24, 48), GLATT, { 0, 0, 8 * s }) end
	end
end)
neu("mines", "ruecken", function(b)
	b("Bauch", "z", V(0.36, 1.7, 1.7), V(0, 0.35, 1.75), DUNKEL, METALL, VORN)
	b("Bauch", "z", V(0.42, 1.1, 1.1), V(0, 0.35, 1.8), STAHL, METALL, VORN)
	b("Bauch", "k", V(0.46, 0.46, 0.46), V(0, 0.35, 2.02), ROT, NEON)
	for i = 0, 3 do b("Bauch", "q", V(0.3, 0.3, 0.38), V(math.cos(i * math.pi / 2 + 0.78) * 0.72, 0.35 + math.sin(i * math.pi / 2 + 0.78) * 0.72, 1.76), AKZENT, GLATT, { 0, 0, 45 }) end
end)
neu("medkit", "ruecken", function(b)
	b("Bauch", "q", V(1.5, 1.2, 0.5), V(0, 0.4, 1.8), WEISS, GLATT)
	b("Bauch", "q", V(0.8, 0.26, 0.1), V(0, 0.4, 2.08), GRUEN, NEON)
	b("Bauch", "q", V(0.26, 0.8, 0.1), V(0, 0.4, 2.08), GRUEN, NEON)
end)
neu("poison", "ruecken", function(b)
	for _, s in { -1, 1 } do
		b("Bauch", "z", V(1.3, 0.6, 0.6), V(0.42 * s, 0.5, 1.75), C(110, 235, 60), NEON, HOCH)
		b("Bauch", "z", V(0.18, 0.68, 0.68), V(0.42 * s, 1.18, 1.75), STAHL, METALL, HOCH)
		b("Bauch", "z", V(0.18, 0.68, 0.68), V(0.42 * s, -0.18, 1.75), STAHL, METALL, HOCH)
	end
end)
neu("chain", "kopf", function(b) -- Spannungsspule: Mast mit drei Windungen, oben die geladene Kugel
	b("Kuppel", "q", V(0.16, 0.85, 0.16), V(-0.42, 0.98, 0), DUNKEL, METALL, { 0, 0, 14 })
	for i = 0, 2 do b("Kuppel", "z", V(0.09, 0.5 - 0.09 * i, 0.5 - 0.09 * i), V(-0.38 - 0.06 * i, 0.82 + 0.22 * i, 0), if i == 1 then CYAN else C(196, 112, 60), if i == 1 then NEON else METALL, { 0, 0, 104 }) end
	b("Kuppel", "k", V(0.36, 0.36, 0.36), V(-0.55, 1.5, 0), CYAN, NEON)
end)
neu("slow", "schulter", function(b)
	for _, s in { -1, 1 } do
		local an = if s < 0 then "SchulterL" else "SchulterR"
		b(an, "q", V(0.26, 1, 0.26), V(0.3 * s, 0.75, 0), EIS, GLATT, { 0, 45, -20 * s }, 0.15)
		b(an, "q", V(0.2, 0.7, 0.2), V(0.55 * s, 0.6, 0.26), WEISS, GLATT, { 24, 45, -40 * s }, 0.1)
		b(an, "q", V(0.2, 0.6, 0.2), V(0.1 * s, 0.66, -0.26), CYAN, NEON, { -20, 45, 0 })
	end
end)
neu("tank", "schulter", function(b)
	for _, s in { -1, 1 } do
		local an = if s < 0 then "SchulterL" else "SchulterR"
		b(an, "q", V(0.24, 1.5, 1.5), V(0.5 * s, 0.05, 0), HELL, METALL, { 0, 0, 12 * s })
		b(an, "q", V(0.08, 1.1, 0.24), V(0.65 * s, 0.05, 0), GOLD, METALL, { 0, 0, 12 * s })
	end
end)
neu("hp", "brust", function(b)
	b("Bauch", "q", V(1.7, 0.8, 0.22), V(0, -0.35, -1.36), STAHL, METALL, { 12, 0, 0 })
	b("Bauch", "q", V(0.5, 0.16, 0.08), V(0, -0.35, -1.5), GRUEN, NEON, { 12, 0, 0 })
	b("Bauch", "q", V(0.16, 0.5, 0.08), V(0, -0.35, -1.5), GRUEN, NEON, { 12, 0, 0 })
end)
neu("lastst", "stirn", function(b)
	b("Kuppel", "z", V(0.2, 1.52, 1.52), V(0, 0.42, 0), ROT, GLATT, HOCH)
	b("Kuppel", "q", V(0.16, 0.8, 0.05), V(0.14, 0.1, 0.86), ROT, GLATT, { 16, 0, 14 })
	b("Kuppel", "q", V(0.16, 0.65, 0.05), V(-0.12, 0.14, 0.84), ROT, GLATT, { 20, 0, -12 })
end)
neu("crit", "stirn", function(b)
	b("Kuppel", "z", V(0.12, 0.52, 0.52), V(0.27, 0.05, -0.82), SCHWARZ, METALL, VORN)
	b("Kuppel", "z", V(0.14, 0.3, 0.3), V(0.27, 0.05, -0.84), ROT, NEON, VORN)
end)
neu("dodge", "kopf", function(b)
	b("Kuppel", "q", V(0.1, 0.62, 0.62), V(-0.8, 0.3, 0), C(28, 120, 76), GLATT)
	b("Kuppel", "q", V(0.12, 0.26, 0.26), V(-0.84, 0.3, 0), CYAN, NEON)
end)
neu("spd", "fuss", function(b)
	for _, st in { "StiefelL", "StiefelR" } do
		for _, s in { -1, 1 } do b(st, "w", V(0.1, 0.5, 0.7), V(0.42 * s, 0.3, 0.3), CYAN, NEON) end
	end
end)
neu("jump", "fuss", function(b)
	for _, st in { "StiefelL", "StiefelR" } do
		for i = 0, 2 do b(st, "z", V(0.08, 0.84, 0.84), V(0, 0.28 + 0.2 * i, 0.1), if i == 1 then AKZENT else GOLD, METALL, { 0, 0, 90 + (if i % 2 == 0 then 9 else -9) }) end
	end
end)
neu("mag", "gurt", function(b)
	for i = -2, 2 do b("Bauch", "z", V(0.42, 0.2, 0.2), V(0.42 * i, 0.32 * i + 0.1, -1.36 + 0.09 * math.abs(i)), GOLD, METALL, { 0, 0, -50 }) end
end)
neu("gren", "gurt", function(b)
	for _, s in { -1, 1 } do
		b("Bauch", "k", V(0.52, 0.52, 0.52), V(1.18 * s, -0.55, 0.45), C(72, 128, 62), GLATT)
		b("Bauch", "z", V(0.16, 0.24, 0.24), V(1.18 * s, -0.24, 0.45), HELL, METALL, HOCH)
	end
end)
neu("glass", "brust", function(b)
	for _, x in { { 0.35, 0.55, 35 }, { 0.6, 0.2, -30 }, { 0.42, -0.1, 40 } } do b("Bauch", "q", V(0.07, 0.5, 0.06), V(x[1], x[2], -1.3 + 0.12 * x[1]), WEISS, NEON, { 0, 0, x[3] }) end
end)
neu("regen", "antenne", function(b)
	b("Kuppel", "q", V(0.5, 0.16, 0.12), V(0.35, 1.62, 0), GRUEN, NEON)
	b("Kuppel", "q", V(0.16, 0.5, 0.12), V(0.35, 1.62, 0), GRUEN, NEON)
end)
neu("beben", "fuss", function(b) -- Stampfer: eiserne Sohlen mit Dornen
	for _, st in { "StiefelL", "StiefelR" } do
		b(st, "q", V(1.0, 0.26, 1.35), V(0, -0.3, -0.06), DUNKEL, METALL)
		b(st, "q", V(1.04, 0.08, 1.39), V(0, -0.18, -0.06), ORANGE, NEON)
		for i = -1, 1 do b(st, "w", V(0.24, 0.42, 0.34), V(0.3 * i, -0.12, -0.84), HELL, METALL, { -90, 0, 0 }) end
	end
end)
neu("start", "fuss", function(b) -- Startdüsen seitlich am Stiefel
	for _, st in { "StiefelL", "StiefelR" } do
		for _, s in { -1, 1 } do
			b(st, "z", V(0.7, 0.26, 0.26), V(0.5 * s, 0.16, 0.24), STAHL, METALL, { 0, 90, 20 })
			b(st, "z", V(0.12, 0.2, 0.2), V(0.5 * s, 0.04, 0.6), ORANGE, NEON, { 0, 90, 20 })
		end
	end
end)
neu("koeder", "ruecken", function(b) -- der falsche Roboter, flach zusammengelegt auf dem Rücken
	b("Bauch", "q", V(1.3, 1.1, 0.14), V(0, 0.15, 1.6), C(206, 74, 62), METALL)
	b("Bauch", "q", V(0.95, 0.75, 0.14), V(0, 1.1, 1.62), C(206, 74, 62), METALL)
	for _, s in { -1, 1 } do
		b("Bauch", "q", V(0.22, 0.14, 0.08), V(0.22 * s, 1.14, 1.72), AKZENT, NEON)
		b("Bauch", "q", V(0.16, 2.1, 0.2), V(0.42 * s, 0.5, 1.5), DUNKEL, METALL)
	end
	b("Bauch", "z", V(0.08, 0.66, 0.66), V(0, 0.15, 1.7), WEISS, GLATT, VORN)
	b("Bauch", "z", V(0.1, 0.36, 0.36), V(0, 0.15, 1.72), ROT, GLATT, VORN)
end)
neu("wall", "brust", function(b) -- eingeklappte Sturmplatten
	for i = 0, 2 do
		b("Bauch", "q", V(1.5 - 0.2 * i, 0.34, 0.16), V(0, 0.32 - 0.38 * i, -1.38 - 0.05 * i), if i == 1 then HELL else STAHL, METALL, { 14, 0, 0 })
		b("Bauch", "q", V(1.3 - 0.2 * i, 0.06, 0.18), V(0, 0.14 - 0.38 * i, -1.4 - 0.05 * i), ORANGE, NEON, { 14, 0, 0 })
	end
end)
neu("reserve", "gurt", function(b) -- volles Magazin an der Hüfte
	b("Bauch", "q", V(0.34, 0.95, 0.5), V(1.24, -0.5, -0.3), DUNKEL, METALL, { 10, 0, -8 })
	b("Bauch", "q", V(0.4, 0.16, 0.56), V(1.2, -0.02, -0.38), ROT, METALL, { 10, 0, -8 })
	for i = 0, 2 do b("Bauch", "q", V(0.38, 0.1, 0.24), V(1.26, -0.3 - 0.22 * i, -0.28), AKZENT, NEON, { 10, 0, -8 }) end
end)
neu("sammler", "hand", function(b) -- Magnet an der linken Hand
	b("HandL", "z", V(0.3, 1.0, 1.0), V(0, 0, -0.35), ROT, METALL, VORN)
	b("HandL", "z", V(0.12, 0.82, 0.82), V(0, 0, -0.54), CYAN, NEON, VORN)
	b("HandL", "z", V(0.36, 0.4, 0.4), V(0, 0, -0.1), DUNKEL, METALL, VORN)
	b("HandL", "q", V(0.5, 0.12, 0.34), V(0.2, 0.2, -0.66), C(180, 96, 52), METALL, { 0, 20, 30 })
end)
A.LISTE = LISTE

local FORM: { [string]: Enum.PartType } = { q = Enum.PartType.Block, k = Enum.PartType.Ball, z = Enum.PartType.Cylinder }
-- Manche Skins machen Bauch, Kopf oder Stiefel dicker: Der Aufsatz steckte dann darin. Er rückt darum nach außen, bis das meiste von ihm zu sehen ist.
-- stuecke = seine Teile an einem Körperteil, s = Maß der Figur
type Stueck = { teil: any, naht: Weld }
local function lage(p: BasePart): CFrame -- aus der Verbindung gerechnet: Gleich nach dem Anziehen stehen die Teile noch nicht an ihrem Platz
	local j: any = p:FindFirstChildOfClass("Weld") or p:FindFirstChildOfClass("Motor6D")
	if j and j.Part0 and (j:IsA("Weld") or j.Name == "SkinZug") then return j.Part0.CFrame * j.C0 * (if j:IsA("Weld") then CFrame.new() else j.Transform) end
	return p.CFrame
end
type Umriss = { { any } } -- je sichtbares Teil der Figur: Lage, Kehrwert, halbe Größe, rund?, Walze?
local function umriss(figur: Model): Umriss
	local l: Umriss = {}
	for _, p in figur:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency > 0.7 or p.Parent and p.Parent.Name == "Aufsatz" then continue end
		local cf = lage(p)
		local form = if p:IsA("Part") then p.Shape else nil -- Keile haben keine
		table.insert(l, { cf.Position, cf:Inverse(), p.Size / 2, p:FindFirstChildOfClass("SpecialMesh") ~= nil or form == Enum.PartType.Ball, form == Enum.PartType.Cylinder })
	end
	return l
end
local function hinausruecken(alles: Umriss, an: BasePart, stuecke: { Stueck }, s: number)
	local mitte = V(0, 0, 0)
	for _, e in stuecke do mitte += e.naht.C0.Position / #stuecke end
	-- nach vorn, hinten, links oder rechts: dorthin, wo der Aufsatz ohnehin sitzt; sonst nach oben
	local weg = if math.max(math.abs(mitte.X), math.abs(mitte.Z)) < 0.12 * s then V(0, 1, 0) elseif math.abs(mitte.X) > math.abs(mitte.Z) then V(math.sign(mitte.X), 0, 0) else V(0, 0, math.sign(mitte.Z))
	local hier = an.CFrame * mitte
	local koerper: Umriss = {}
	for _, k in alles do
		if (k[1] - hier).Magnitude < k[3].Magnitude + 1.6 * s then table.insert(koerper, k) end
	end
	local function frei(d: number): number
		local n = 0
		for _, e in stuecke do
			local g = e.teil.Size
			local punkt = an.CFrame * (e.naht.C0.Position + weg * (d + math.min(g.X, g.Y, g.Z) * 0.5))
			local zu = false
			for _, k in koerper do
				local q, h = k[2] * punkt, k[3]
				local x, y, z = q.X / h.X, q.Y / h.Y, q.Z / h.Z
				if math.abs(x) < 1 and math.abs(y) < 1 and math.abs(z) < 1 and (not k[4] or x * x + y * y + z * z < 1) and (not k[5] or y * y + z * z < 1) then
					zu = true
					break
				end
			end
			if not zu then n += 1 end
		end
		return n / #stuecke
	end
	local best, wie = 0, frei(0)
	for i = 1, 10 do
		if wie >= 0.75 then break end
		local f = frei(i * 0.12 * s)
		if f > wie then best, wie = i * 0.12 * s, f end
	end
	if best == 0 then return end
	for _, e in stuecke do
		local c = e.naht.C0
		if an.Name == "Kuppel" and math.abs(c.X) + math.abs(c.Z) < 0.1 * s then continue end -- ein Reif um den Kopf bleibt in der Mitte
		e.naht.C0 = c + weg * best
		e.teil.CFrame = an.CFrame * e.naht.C0
	end
end
local lauscht: { [Model]: RBXScriptConnection } = setmetatable({}, { __mode = "k" }) :: any -- je Figur eine Verbindung für das Energieschild
-- Hängt die Aufsätze an die Figur; gibt zurück, wie viele Fähigkeiten man jetzt sieht (für die Prüfungen)
function A.anbauen(figur: Model, ups: string): number
	local alt = figur:FindFirstChild("Aufsatz")
	if alt then alt:Destroy() end
	if lauscht[figur] then
		lauscht[figur]:Disconnect()
		lauscht[figur] = nil
	end
	local hoechstens = if Leistung.stufe >= 3 then 6 elseif Leistung.stufe == 2 then 3 else 0
	if hoechstens == 0 or ups == "" then return 0 end
	local hat: { [string]: boolean } = {}
	for id in string.gmatch(ups, "(%a+)%d") do hat[id] = true end
	for _, c in KP.KOMBOS do
		if hat[c.a] and hat[c.b] then hat["k_" .. c.id] = true end
	end
	local ordner = Instance.new("Folder")
	ordner.Name = "Aufsatz"
	local mass = figur:GetAttribute("Mass")
	local s: number = if type(mass) == "number" then mass else 1
	local belegt: { [string]: boolean } = {}
	local n = 0
	local koerper = if figur:FindFirstChild("SkinBild") then umriss(figur) else nil
	for _, e in LISTE do
		if n >= hoechstens then break end
		if not hat[e.id] or belegt[e.a.platz] then continue end
		belegt[e.a.platz] = true
		n += 1
		local je: { [string]: { an: BasePart, stuecke: { Stueck } } } = {} -- was links und rechts am selben Teil sitzt, rückt jedes für sich nach außen
		e.a.f(function(anName: string, form: string, groesse: Vector3, ort: Vector3, farbe: Color3, mat: Enum.Material?, dreh: Dreh, durch: number?)
			local an = figur:FindFirstChild(anName)
			if not an or not an:IsA("BasePart") then return end
			local p: any = Instance.new(if form == "w" then "WedgePart" else "Part")
			if FORM[form] then p.Shape = FORM[form] end
			p.Name = "Aufsatz_" .. e.id
			p.Size, p.Color, p.Material, p.Transparency = groesse * s, farbe, mat or GLATT, durch or 0
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, true
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			-- Maße der Liste stammen vom früheren, runderen Körper: an den schlanken Roboter heranrücken
			if anName == "Bauch" and e.a.platz ~= "huelle" then
				ort = V(ort.X * 0.78, ort.Y - 0.2, if ort.Z > 0 then ort.Z - 0.42 else ort.Z + 0.68)
			elseif anName == "SchulterL" then
				ort += V(0.32, 0.14, 0)
			elseif anName == "SchulterR" then
				ort += V(-0.32, 0.14, 0)
			elseif anName == "HandL" then
				ort += V(0.41, 0, 0)
			end
			local d = dreh or { 0, 0, 0 }
			local w = Instance.new("Weld")
			w.Part0, w.Part1 = an, p
			w.C0 = CFrame.new(ort * s) * CFrame.Angles(math.rad(d[1]), math.rad(d[2]), math.rad(d[3]))
			w.Parent = p
			p.CFrame = an.CFrame * w.C0
			p.Parent = ordner
			local seite = anName .. (if e.a.platz ~= "ruecken" and math.abs(ort.X) > 0.4 then tostring(math.sign(ort.X)) else "")
			local g = je[seite] or { an = an, stuecke = {} }
			je[seite] = g
			table.insert(g.stuecke, { teil = p, naht = w })
		end)
		if koerper and e.a.platz ~= "huelle" then
			for _, g in je do hinausruecken(koerper, g.an, g.stuecke, s) end
		end
	end
	ordner.Parent = figur
	-- Energieschild: nur zu sehen, solange es geladen ist
	local huelle = ordner:FindFirstChild("Aufsatz_shield")
	if huelle and huelle:IsA("BasePart") then
		local function zeigen() huelle.Transparency = if figur:GetAttribute("Schild") == true then 0.35 else 1 end
		zeigen()
		lauscht[figur] = figur:GetAttributeChangedSignal("Schild"):Connect(zeigen)
	end
	return n
end

local function gekommen(figur: Instance)
	if not figur:IsA("Model") then return end
	task.spawn(function()
		-- die Teile einer Figur können einen Augenblick nach ihr ankommen
		for _ = 1, 8 do
			task.wait(0.25)
			if not figur.Parent then return end
			if figur:FindFirstChild("Bauch") and figur:FindFirstChild("StiefelR") and figur:FindFirstChild("Kuppel") then break end
		end
		local ups = figur:GetAttribute("Ups")
		local ich = Players.LocalPlayer
		if type(ups) ~= "string" or ich and ich.Character == figur then return end
		A.anbauen(figur, ups)
		-- Der Skin kommt oft später (SkinLeben.luau zieht einen nach dem anderen an): dann neu, passend zu seiner Gestalt
		figur.ChildAdded:Connect(function(k: Instance)
			if k.Name ~= "SkinBild" then return end
			task.delay(0.1, function() -- nicht im selben Bild wie das Anziehen
				if figur.Parent and k.Parent then A.anbauen(figur, ups) end
			end)
		end)
	end)
end
function A.start()
	for _, kind in workspace:GetChildren() do gekommen(kind) end
	workspace.ChildAdded:Connect(gekommen)
	-- Grafik gewechselt (von Hand oder durch „Auto“): alle Figuren passend zur neuen Stufe, höchstens eine je Bild
	local stufe = Leistung.stufe
	task.spawn(function()
		while true do
			task.wait(1)
			if Leistung.stufe == stufe then continue end
			stufe = Leistung.stufe
			for _, m in workspace:GetChildren() do
				if m:IsA("Model") and m.Parent and type(m:GetAttribute("Ups")) == "string" and not (Players.LocalPlayer and Players.LocalPlayer.Character == m) then
					A.anbauen(m, m:GetAttribute("Ups") :: string)
					task.wait()
				end
			end
		end
	end)
end

return A
