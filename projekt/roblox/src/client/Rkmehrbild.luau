--!strict
-- Raketenkrieg: Bild und Ton zu Rkmehr.luau – Wetter, Warnkreise, Versorgungskiste, Kommando (F / Steuerkreuz rechts / Knopf), Gegner zeigen,
-- Fangnetz, Basis-Stufe, Notstrom und Überstunde. Modelle der Bauten: Basenbild.luau und Feldbild.luau; Raketen und Rauchwolke: Raketenbild.luau.
-- Welche Funktionen gerufen werden, steht oben in Mehr.luau. Alles hier ist nur fürs Auge: Wen ein Kreis trifft, entscheidet der Server.
-- Warnkreise und die Sicht im Sturm sind auf jeder Grafik-Stufe gleich; Teilchen und Lichter gibt es erst ab „Mittel“.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local X = require(RS.Shared.RkZusatz)
local RkFeld = require(RS.Shared.RkFeld)
local Bau = require(RS.Shared.Bau)
local S = require(RS.Shared.Sprache)
local Form = require(RS.Shared.Form)
local Netz = require(RS.Shared.Netz)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Raketenbild = require(script.Parent.Raketenbild)
local Basenbild = require(script.Parent.Basenbild)
local Feldbild = require(script.Parent.Feldbild)
local Kaufbau = require(script.Parent.Kaufbau)
local Lenkbild = require(script.Parent.Lenkbild)
local Basismenue = require(script.Parent.Basismenue)
local Ansage = require(script.Parent.Ansage)
local Glas = require(script.Parent.Glas)
local Werk = require(script.Parent.Werk)
local Hud = require(script.Parent.Hud)
local Ton = require(script.Parent.Ton)
local W = Effekte.bausteine

local M = {}
M.gui = nil :: any
local Gui: any = nil
local rgb = Color3.fromRGB
local PI = math.pi
local NEON, GLATT, METALL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal
local WEISS, SCHWARZ, ROT, GRUEN, GOLD = rgb(246, 248, 252), rgb(26, 22, 24), rgb(236, 44, 36), rgb(120, 236, 130), rgb(255, 196, 52)
local STROM, ORANGE = rgb(64, 150, 255), rgb(255, 150, 40)
local Aktion = Netz.holen("Aktion")
local spieler = Players.LocalPlayer

-- ---------- Töne ----------
-- Nummern aus Roblox-Sammlungen, in Studio noch nicht angehört; darum hat jeder einen Ersatz, den es sicher gibt
for name, e in {
	rk_sturm = { id = { 9114156616 }, laut = 1.1, ersatz = { "knall", 0.4, 0.2 } }, -- heulender Wind, läuft als Schleife
	rk_schlag = { id = { 9125404340 }, laut = 1.6, ersatz = { "knall", 1.2 } }, -- Blitz schlägt ein
	rk_knistern = { id = { 9116279561 }, laut = 1.2, ersatz = { "treffer", 1.6, 0.4 } }, -- Funken vor dem Schlag, Schweißarme
	rk_kistelandung = { id = { 9116603883 }, laut = 1.5, ersatz = { "schwer", 0.5 } }, -- schweres Metall
	rk_servo = { id = { 9118377325 }, laut = 1.2, ersatz = { "laden", 0.8, 0.5 } }, -- Drohne, Aufklärer
	rk_summen = { id = { 9116389843 }, laut = 0.9, ersatz = { "laden", 0.5, 0.3 } }, -- Reparaturfeld, Schleife
} :: { [string]: any } do
	if not Ton.NEU[name] then (Ton.NEU :: any)[name] = e end
end

-- ---------- Zeichen für Knopf und Anzeige ----------
do
	local Z = Glas.ZEICHEN :: any
	Z.rk_duese = { { "s", 0.24, 0.86, 0.26, 0.34, 180, ton = "g" }, { "s", 0.76, 0.86, 0.26, 0.34, 180, ton = "g" }, { "s", 0.24, 0.79, 0.12, 0.2, 180 }, { "s", 0.76, 0.79, 0.12, 0.2, 180 }, -- Rückenpaket mit Totenkopf
		{ "b", 0.24, 0.42, 0.3, 0.6, 0, 0.45, 0.1, k = true }, { "b", 0.76, 0.42, 0.3, 0.6, 0, 0.45, 0.1, k = true }, { "b", 0.5, 0.42, 0.34, 0.4, 0, 0.12, k = true }, { "x", 0.42, 0.37, 0.13, 0.1, 22, 0.3 }, { "x", 0.58, 0.37, 0.13, 0.1, -22, 0.3 },
		{ "x", 0.5, 0.53, 0.2, 0.05, 0, 0.3 }, { "x", 0.24, 0.24, 0.3, 0.05 }, { "x", 0.76, 0.24, 0.3, 0.05 }, { "s", 0.05, 0.55, 0.14, 0.3, -24 }, { "s", 0.95, 0.55, 0.14, 0.3, 24 } }
	Z.rk_feld = { { "r", 0.5, 0.84, 0.94, 0.26, ton = "g", d = 0.06 }, { "b", 0.5, 0.74, 0.44, 0.3, 0, 0.14, k = true }, { "x", 0.5, 0.75, 0.24, 0.09, 0, 0.3 }, { "b", 0.27, 0.44, 0.12, 0.46, 24, 0.4, k = true }, { "b", 0.73, 0.44, 0.12, 0.46, -24, 0.4, k = true }, -- Kasten mit Schweißarmen
		{ "b", 0.12, 0.33, 0.1, 0.36, -22, 0.4 }, { "b", 0.88, 0.33, 0.1, 0.36, 22, 0.4 }, { "b", 0.18, 0.2, 0.17, 0.17, 0, 0.5, k = true }, { "b", 0.82, 0.2, 0.17, 0.17, 0, 0.5, k = true }, { "s", 0.05, 0.53, 0.14, 0.2, 180, ton = "g" }, { "s", 0.95, 0.53, 0.14, 0.2, 180, ton = "g" },
		{ "b", 0.5, 0.36, 0.05, 0.3, 0, 0.5 }, { "b", 0.5, 0.18, 0.13, 0.13, 0, 0.5, ton = "g" } }
	Z.rk_blick = { { "b", 0.5, 0.17, 1, 0.07, 0, 0.5 }, { "b", 0.17, 0.27, 0.09, 0.2, 0, 0.2, k = true }, { "b", 0.83, 0.27, 0.09, 0.2, 0, 0.2, k = true }, { "b", 0.32, 0.4, 0.4, 0.09, 24, 0.3 }, { "b", 0.68, 0.4, 0.4, 0.09, -24, 0.3 }, -- Drohne mit einem Auge
		{ "b", 0.5, 0.56, 0.58, 0.5, 0, 0.5, k = true }, { "x", 0.5, 0.56, 0.36, 0.34, 0, 0.5 }, { "b", 0.5, 0.56, 0.21, 0.21, 0, 0.5, ton = "g" }, { "b", 0.46, 0.52, 0.06, 0.06, 0, 0.5 }, { "s", 0.32, 0.9, 0.13, 0.26, 196 }, { "s", 0.68, 0.9, 0.13, 0.26, 164 }, { "s", 0.5, 0.94, 0.12, 0.2, 180, ton = "g" } }
	Z.rk_sturm = { { "b", 0.56, 0.1, 0.8, 0.12, -4, 0.5 }, { "b", 0.42, 0.27, 0.84, 0.13, 3, 0.5, k = true }, { "b", 0.56, 0.44, 0.62, 0.12, -3, 0.5 }, { "b", 0.46, 0.6, 0.44, 0.11, 4, 0.5, k = true }, { "b", 0.55, 0.75, 0.28, 0.1, -4, 0.5 }, { "b", 0.5, 0.9, 0.15, 0.1, 0, 0.5, ton = "g" }, -- Trichter mit Brocken
		{ "b", 0.08, 0.5, 0.11, 0.11, 30, 0.2, ton = "g" }, { "b", 0.94, 0.62, 0.12, 0.12, 20, 0.2, ton = "g" }, { "b", 0.16, 0.76, 0.09, 0.09, 50, 0.2 }, { "x", 0.36, 0.27, 0.13, 0.06, 18, 0.3 }, { "x", 0.6, 0.27, 0.13, 0.06, -18, 0.3 } }
	Z.rk_strom = { { "b", 0.5, 0.92, 0.7, 0.13, 0, 0.2, k = true }, { "b", 0.5, 0.78, 0.38, 0.1, 0, 0.4 }, { "b", 0.5, 0.65, 0.3, 0.1, 0, 0.4, ton = "n" }, { "b", 0.5, 0.52, 0.38, 0.1, 0, 0.4 }, { "b", 0.5, 0.33, 0.56, 0.24, 0, 0.5, k = true }, { "x", 0.5, 0.33, 0.26, 0.09, 0, 0.5 }, -- Hochspannungs-Spule, an den Seiten springt es über
		{ "b", 0.14, 0.24, 0.05, 0.24, 52, 0.4, ton = "g" }, { "b", 0.07, 0.42, 0.05, 0.22, -14, 0.4, ton = "g" }, { "b", 0.13, 0.58, 0.045, 0.18, -58, 0.4, ton = "g" }, { "b", 0.86, 0.24, 0.05, 0.24, -52, 0.4, ton = "g" }, { "b", 0.93, 0.42, 0.05, 0.22, 14, 0.4, ton = "g" }, { "b", 0.87, 0.58, 0.045, 0.18, 58, 0.4, ton = "g" }, { "b", 0.5, 0.1, 0.05, 0.2, 10, 0.4, ton = "g" } }
	Z.rk_regen = { { "b", 0.34, 0.36, 0.42, 0.42, 14, 0.16, k = true }, { "b", 0.34, 0.36, 0.42, 0.42, 59, 0.16, k = true }, { "x", 0.34, 0.36, 0.2, 0.2, 0, 0.5 }, { "s", 0.3, 0.05, 0.1, 0.16, 0, ton = "g" }, { "s", 0.44, 0.07, 0.08, 0.14, 0, ton = "g" }, -- glühende Mutter, Träger und Blech stürzen herab
		{ "b", 0.76, 0.5, 0.17, 0.5, 24, 0.08, k = true }, { "x", 0.76, 0.5, 0.05, 0.36, 24 }, { "s", 0.88, 0.16, 0.1, 0.2, 24, ton = "g" }, { "b", 0.36, 0.8, 0.34, 0.15, -28, 0.1, k = true }, { "s", 0.62, 0.92, 0.16, 0.14, 160 }, { "b", 0.12, 0.72, 0.09, 0.09, 40, 0.2, ton = "g" } }
	Z.rk_kiste = { { "s", 0.14, 0.13, 0.16, 0.24, 0 }, { "s", 0.86, 0.13, 0.16, 0.24, 0 }, { "b", 0.5, 0.3, 0.96, 0.17, 0, 0.12, k = true }, { "b", 0.5, 0.66, 0.86, 0.58, 0, 0.06, k = true }, { "b", 0.1, 0.62, 0.12, 0.72, 0, 0.1, ton = "n" }, { "b", 0.9, 0.62, 0.12, 0.72, 0, 0.1, ton = "n" }, -- Panzerkiste mit Schädel und Dornen
		{ "x", 0.39, 0.58, 0.18, 0.14, 20, 0.3 }, { "x", 0.61, 0.58, 0.18, 0.14, -20, 0.3 }, { "b", 0.4, 0.6, 0.07, 0.06, 20, 0.5, ton = "g" }, { "b", 0.6, 0.6, 0.07, 0.06, -20, 0.5, ton = "g" }, { "x", 0.5, 0.8, 0.3, 0.1, 0, 0.2 }, { "b", 0.45, 0.8, 0.03, 0.1 }, { "b", 0.55, 0.8, 0.03, 0.1 } }
	Z.rk_not = { { "s", 0.14, 0.42, 0.34, 0.3, 78, ton = "g" }, { "s", 0.86, 0.42, 0.34, 0.3, -78, ton = "g" }, { "b", 0.5, 0.44, 0.46, 0.5, 0, 0.5, 0.06, k = true }, { "x", 0.5, 0.42, 0.2, 0.26, 0, 0.5 }, { "b", 0.5, 0.42, 0.1, 0.15, 0, 0.5, ton = "g" }, { "b", 0.5, 0.74, 0.62, 0.13, 0, 0.3, k = true }, { "b", 0.5, 0.9, 0.86, 0.16, 0, 0.2, k = true }, { "x", 0.27, 0.9, 0.06, 0.16, 24 }, { "x", 0.42, 0.9, 0.06, 0.16, 24 }, { "x", 0.57, 0.9, 0.06, 0.16, 24 }, { "x", 0.72, 0.9, 0.06, 0.16, 24 } } -- Drehlicht
	Z.rk_ueber = { { "s", 0.26, 0.16, 0.22, 0.34, -20, ton = "g" }, { "s", 0.5, 0.1, 0.24, 0.4, 0, ton = "g" }, { "s", 0.74, 0.16, 0.22, 0.34, 20, ton = "g" }, { "b", 0.5, 0.6, 0.76, 0.76, 0, 0.5, k = true }, { "x", 0.38, 0.54, 0.17, 0.13, 22, 0.3 }, { "x", 0.62, 0.54, 0.17, 0.13, -22, 0.3 }, { "b", 0.39, 0.55, 0.06, 0.06, 0, 0.5, ton = "g" }, { "b", 0.61, 0.55, 0.06, 0.06, 0, 0.5, ton = "g" }, -- brennender Schädel, die Zähne sind Zählwerk
		{ "x", 0.5, 0.78, 0.4, 0.15, 0, 0.15 }, { "b", 0.38, 0.78, 0.05, 0.15 }, { "b", 0.46, 0.78, 0.05, 0.15 }, { "b", 0.54, 0.78, 0.05, 0.15 }, { "b", 0.62, 0.78, 0.05, 0.15 } }
end

-- ---------- Alles, was gerade läuft ----------
type Ding = { ab: number, sek: number, ort: Instance?, bild: ((number, number) -> ())?, ende: (() -> ())? }
local dinge: { Ding } = {}
M.dinge = dinge -- für die Prüfungen
local function ordner(): Instance
	local o = workspace:FindFirstChild("RkZusatzbild")
	if not o then
		o = Instance.new("Folder")
		o.Name = "RkZusatzbild"
		o.Parent = workspace
	end
	return o :: Instance
end
-- bild(x, jetzt): x läuft von 0 bis 1. Danach kommt „ende“, und ort verschwindet
local function ding(sek: number, ort: Instance?, bild: ((number, number) -> ())?, ende: (() -> ())?): Ding
	local d: Ding = { ab = os.clock(), sek = math.max(0.05, sek), ort = ort, bild = bild, ende = ende }
	table.insert(dinge, d)
	return d
end
local function schluss(d: Ding)
	local i = table.find(dinge, d)
	if i then table.remove(dinge, i) end
	if d.ende then d.ende() end
	if d.ort then d.ort:Destroy() end
end
local function dingeBild(jetzt: number)
	for i = #dinge, 1, -1 do
		local d = dinge[i]
		local x = (jetzt - d.ab) / d.sek
		if x >= 1 then
			if d.bild then d.bild(1, jetzt) end
			schluss(d)
		elseif d.bild then
			d.bild(x, jetzt)
		end
	end
end
local function modell(name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = ordner()
	return m
end
-- Alles am Boden folgt dem Gelände: In Gräben und Trichtern liegt es unten, nicht darüber. (Im Tunnel nennt der Server die Höhe selbst.)
local function amBoden(p: Vector3): Vector3
	return if p.Y < -0.5 then p else Vector3.new(p.X, RkFeld.boden(p.X, p.Z), p.Z)
end
local function scheibe(eltern: Instance, name: string, pos: Vector3, r: number, hoch: number, farbe: Color3, durch: number, mat: Enum.Material?): Part
	local p = W.teil(name, Enum.PartType.Cylinder, mat or GLATT)
	p.Color, p.Transparency = farbe, durch
	p.Size = Vector3.new(0.08, r * 2, r * 2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, hoch, 0)) * CFrame.Angles(0, 0, PI / 2)
	p.Parent = eltern
	return p
end
local function kranz(eltern: Instance, name: string, pos: Vector3, r: number, hoch: number, farbe: Color3, n: number, voll: number, dick: number): { Part }
	local l = {}
	for i = 1, n do
		local p = W.teil(name, nil, NEON)
		p.Color = farbe
		p.Size = Vector3.new(2 * r * math.tan(PI / n) * voll, 0.12, dick)
		p.CFrame = CFrame.new(pos + Vector3.new(0, hoch, 0)) * CFrame.Angles(0, i * 2 * PI / n, 0) * CFrame.new(0, 0, -(r - dick / 2))
		if pos.Y > RkFeld.UNTEN + 1 then p.CFrame += Vector3.new(0, RkFeld.boden(p.Position.X, p.Position.Z) - pos.Y, 0) end
		p.Parent = eltern
		l[i] = p
	end
	return l
end
local function teamFarbe(i: any): Color3 return if D.TEAMFARBEN[(tonumber(i) or -9) + 1] then Bau.farbe(D.TEAMFARBEN[i + 1][1]) else WEISS end
local function ansage(t: string, unter: string?, farbe: Color3, ton: string?, tempo: number?) Ansage.sagen(t, unter, farbe, ton, tempo) end
local erklaert: { [string]: boolean } = {} -- je Besuch erklärt sich alles genau einmal
M.erklaert = erklaert
local function einmal(was: string, text: string, gut: boolean?)
	if erklaert[was] then return end
	erklaert[was] = true
	if Gui then Gui.meldung(text, gut ~= false) end
end
local function ruck(pos: Vector3, weit: number, stark: number)
	local cam = workspace.CurrentCamera
	local nah = if cam then math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / weit, 0, 1) else 0
	Effekte.beben = math.min(1, Effekte.beben + nah * nah * stark)
end

-- ---------- Warnkreise ----------
-- Überall dasselbe Muster: weißer Rand, gefüllte Fläche, dunkle Querstreifen, und eine zweite Fläche wächst, bis sie im Augenblick des Schlages den Rand
-- berührt. Rot = es tut weh, Blau = es lähmt. Der Rand liegt genau da, wo der Server misst.
local WARNFARBE: { [string]: Color3 } = { strom = STROM, regen = ROT, moerser = Color3.fromRGB(255, 150, 60) }
local function warnkreis(e: any)
	local r, sek = tonumber(e.r) or 3, tonumber(e.sek) or 1
	local farbe = WARNFARBE[e.art] or ROT
	local pos = amBoden(e.pos)
	local m = modell("Warnkreis")
	m:SetAttribute("Art", e.art)
	scheibe(m, "Flaeche", pos, r, 0.08, farbe, 0.62)
	local voll = scheibe(m, "Fuellung", pos, 0.2, 0.14, farbe, 0.25, NEON)
	for _, o in { -0.52, 0, 0.52 } do
		local s = W.teil("Streifen")
		s.Color, s.Transparency = SCHWARZ, 0.25
		s.Size = Vector3.new(2 * r * math.sqrt(1 - o * o) * 0.94, 0.06, math.min(0.6, r * 0.16))
		s.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, PI / 4, 0) * CFrame.new(0, 0, o * r)
		s.Parent = m
	end
	kranz(m, "Rand", pos, r, 0.2, WEISS, if r > 6 then 24 else 14, 1.02, 0.35)
	ding(sek, m, function(x: number) voll.Size = Vector3.new(0.08, 2 * r * math.max(0.05, x), 2 * r * math.max(0.05, x)) end)
	if e.art == "strom" then
		Ton.ton("rk_knistern", 0.8, 0.6, pos + Vector3.new(0, 4, 0), 110)
	end
	return m
end

-- ---------- EMP-Gewitter: der Schlag ----------
-- Verästelter Blitz aus dem Himmel. Er steht einen Wimpernschlag still und verblasst dann weich – nichts flackert
local function schlag(pos: Vector3, r: number)
	local m = modell("Schlag")
	local fein = Leistung.stufe >= 2
	local teile: { { p: Part, t: number } } = {}
	local function stueck(a: Vector3, b: Vector3, dick: number)
		for i = 1, if fein then 2 else 1 do
			local p = W.teil("Blitzbahn", nil, NEON)
			local d = if i == 1 then dick else dick * 3
			p.Color = if i == 1 then rgb(236, 246, 255) else STROM
			p.Transparency = if i == 1 then 0 else 0.6
			p.Size = Vector3.new(d, d, (b - a).Magnitude + dick * 0.5)
			p.CFrame = CFrame.lookAt((a + b) / 2, b, Vector3.xAxis)
			p.Parent = m
			table.insert(teile, { p = p, t = p.Transparency })
		end
	end
	local n = if fein then 8 else 5
	local alt = pos + Vector3.new(math.random(-14, 14), 92, math.random(-14, 14))
	for i = 1, n do
		local x = i / n
		local neu = if i == n then pos else alt:Lerp(pos, 1 / (n - i + 1)) + Vector3.new((math.random() - 0.5) * 13, 0, (math.random() - 0.5) * 13) * (1 - x * 0.6)
		stueck(alt, neu, 0.75 - 0.25 * x)
		if fein and i >= 2 and i < n - 1 then
			local hin = Vector3.new(math.random() - 0.5, -0.45, math.random() - 0.5).Unit
			local k = neu + hin * (9 + math.random() * 6)
			stueck(neu, k, 0.32)
			if Leistung.stufe >= 3 then stueck(k, k + (hin + Vector3.new(math.random() - 0.5, -0.3, math.random() - 0.5)).Unit * 7, 0.2) end
		end
		alt = neu
	end
	ding(0.6, m, function(x: number)
		local w = math.clamp((x - 0.2) / 0.8, 0, 1)
		for _, q in teile do q.p.Transparency = q.t + (1 - q.t) * w end
	end)
	Effekte.blitzlicht(pos + Vector3.new(0, 5, 0), rgb(120, 190, 255), 46, 0.5)
	Effekte.ring(pos + Vector3.new(0, 0.5, 0), rgb(150, 210, 255), r * 2, 0.5)
	if fein then Effekte.ring(pos + Vector3.new(0, 0.9, 0), WEISS, r * 1.2, 0.35) end
	Effekte.funken(pos + Vector3.new(0, 1, 0), rgb(170, 220, 255), 4)
	Ton.ton("rk_schlag", 0.9 + math.random() * 0.2, 0.9, pos, 260)
	Ton.ton("rk_emp", 1.3, 0.35, pos, 160)
	ruck(pos, 60, 0.35)
end

-- ---------- Schrottregen: ein Klumpen fällt ----------
local BLECH = { { rgb(158, 78, 48), Enum.Material.CorrodedMetal }, { rgb(128, 134, 146), METALL }, { rgb(214, 162, 54), METALL }, { rgb(84, 90, 104), METALL } } :: { any }
local function klumpen(pos: Vector3, sek: number)
	local m = modell("Schrottklumpen")
	local w = W.teil("Mitte")
	w.Transparency = 1
	w.Parent = m
	for i = 1, if Leistung.stufe >= 2 then 6 else 3 do
		local p = W.teil("Blech", nil, BLECH[i % 4 + 1][2])
		p.Color = BLECH[i % 4 + 1][1]
		p.Size = Vector3.new(0.7 + (i % 3) * 0.7, 0.3 + (i % 2) * 0.35, 1.1 + (i % 4) * 0.5)
		p.Anchored, p.Massless = false, true
		local v = Instance.new("Weld")
		v.Part0, v.Part1 = w, p
		v.C0 = CFrame.new(math.sin(i * 2.3) * 0.7, math.cos(i * 1.7) * 0.6, math.sin(i * 4.1) * 0.7) * CFrame.Angles(i * 1.3, i * 0.9, i * 2.1)
		v.Parent = p
		p.Parent = w
	end
	-- glüht vorn vom Fallen
	local g = W.teil("Glut", Enum.PartType.Ball, NEON)
	g.Color, g.Size, g.Transparency = ORANGE, Vector3.new(1.3, 1.3, 1.3), 0.1
	g.Anchored, g.Massless = false, true
	local v = Instance.new("Weld")
	v.Part0, v.Part1 = w, g
	v.Parent = g
	g.Parent = w
	if Leistung.stufe >= 2 then
		local s = W.strahler(w, "Rauchfahne", W.RAUCH, 1.1, 2, 20, W.zahl(1.2, 2.6, 3.4), W.zahl(0.25, 0.6, 1), rgb(96, 88, 84), 0)
		s.Rate = W.menge(26)
		s.Enabled = true
		local f = W.strahler(w, "Glutfahne", W.SCHEIN, 0.5, 4, 30, W.zahl(0.7, 0.1), W.zahl(0, 1), ORANGE, 1)
		f.Rate = W.menge(20)
		f.Enabled = true
	end
	local von = Vector3.new(math.random(-16, 16), 84, math.random(-16, 16))
	ding(sek, m, function(x: number)
		w.CFrame = CFrame.new(pos + von * (1 - x) ^ 1.15 + Vector3.new(0, 0.8, 0)) * CFrame.Angles(x * 9, x * 5, x * 3)
	end)
	Ton.ton("rk_pfeifen", 0.55, 0.22, pos, 90)
end
local function aufschlag(pos: Vector3)
	Effekte.ring(pos + Vector3.new(0, 0.4, 0), rgb(214, 180, 140), 9, 0.4)
	Effekte.funken(pos + Vector3.new(0, 0.8, 0), GOLD, 3)
	Effekte.truemmer(pos + Vector3.new(0, 0.6, 0), rgb(140, 110, 90))
	Ton.ton("rk_kistelandung", 1.25 + math.random() * 0.2, 0.55, pos, 110)
	Ton.ton("rk_truemmer", 1.1, 0.4, pos, 90)
	ruck(pos, 40, 0.18)
end

-- ---------- Wetter: Licht und Luft ----------
-- Licht und Dunst der Karte gehören Karten.luau und Kartenlicht.luau. Hier liegt nur etwas darüber: ein eigener Farbfilter, und beim Dunst wird auf den
-- Wert der Karte addiert. Schreibt jemand anderes hinein, ist das der neue Grundwert – am Ende steht genau er wieder da.
type Ansicht = { ton: Color3, hell: number, satt: number, kontrast: number, dicht: number, dunst: number, farbe: Color3, anteil: number, fern: Color3?, blende: number? }
local ANSICHT: { [string]: Ansicht } = {
	-- Sandsturm: im Studio geeicht. Ohne „fern“ und „blende“ mischt sich der Dunst mit dem blauen Himmel zu Olivgrün
	sturm = { ton = rgb(255, 232, 204), hell = 0, satt = -0.2, kontrast = -0.04, dicht = 0.2, dunst = 2, farbe = rgb(236, 190, 150), anteil = 1, fern = rgb(226, 166, 122), blende = 0.7 },
	strom = { ton = rgb(196, 212, 255), hell = -0.08, satt = -0.24, kontrast = 0.08, dicht = 0.05, dunst = 1.4, farbe = rgb(74, 88, 126), anteil = 0.6 },
	regen = { ton = rgb(255, 220, 200), hell = -0.05, satt = -0.12, kontrast = 0.05, dicht = 0.07, dunst = 1.8, farbe = rgb(150, 104, 78), anteil = 0.5 },
	ueber = { ton = rgb(255, 200, 192), hell = -0.03, satt = 0.05, kontrast = 0.08, dicht = 0.02, dunst = 0.6, farbe = rgb(150, 50, 44), anteil = 0.35 },
}
M.ANSICHT = ANSICHT
local wetter = { art = nil :: string?, soll = nil :: string?, ist = 0 }
M.wetter = wetter
local filter: ColorCorrectionEffect? = nil
local grund: { [string]: any }, gesetzt: { [string]: any } = {}, {}
local function luft(a: Ansicht?, ist: number)
	local at: any = Lighting:FindFirstChildOfClass("Atmosphere")
	if not at then return end
	for _, name in { "Density", "Haze", "Color", "Decay", "Glare" } do
		local da = at[name]
		if gesetzt[name] == nil or da ~= gesetzt[name] then grund[name] = da end
		local g = grund[name]
		local neu: any = g
		if a and ist > 0 then
			if name == "Density" then neu = math.min(0.62, g + a.dicht * ist) elseif name == "Haze" then neu = math.min(10, g + a.dunst * ist)
			elseif name == "Decay" then neu = if a.fern then (g :: Color3):Lerp(a.fern, ist) else g
			elseif name == "Glare" then neu = if a.blende then g + (a.blende - g) * ist else g
			else neu = (g :: Color3):Lerp(a.farbe, a.anteil * ist) end
		end
		if da ~= neu then at[name] = neu end
		gesetzt[name] = if a and ist > 0 then at[name] else nil
	end
end
local function wetterBild(dt: number)
	local w = wetter
	if w.art ~= w.soll then
		w.ist = math.max(0, w.ist - dt / 2.5)
		if w.ist <= 0 then
			luft(nil, 0)
			w.art = w.soll
		end
	elseif w.art then
		w.ist = math.min(1, w.ist + dt / 3)
	end
	local a = if w.art then ANSICHT[w.art] else nil
	if not a or w.ist <= 0 then
		if filter then
			filter:Destroy()
			filter = nil
		end
		return
	end
	luft(a, w.ist)
	local f = filter
	if not f or not f.Parent then
		f = Instance.new("ColorCorrectionEffect")
		f.Name = "RkWetter"
		f.Parent = Lighting
		filter = f
	end
	local c = f :: ColorCorrectionEffect
	local ruhig = 1 - (1 - w.ist) ^ 2
	c.TintColor = Color3.new(1, 1, 1):Lerp(a.ton, ruhig)
	c.Brightness, c.Saturation, c.Contrast = a.hell * ruhig, a.satt * ruhig, a.kontrast * ruhig
end

-- Teilchen ziehen mit der Kamera mit (ab „Mittel“)
local wolke: Part? = nil
local WIND = Vector3.new(1, 0, 0.35).Unit
local function wolkeWeg()
	local p = wolke
	if not p then return end
	wolke = nil
	for _, e in p:GetChildren() do
		if e:IsA("ParticleEmitter") then e.Enabled = false end
		if e:IsA("Sound") then Werk.tween(e, 1.5, { Volume = 0 }) end
	end
	ding(3, p)
end
local function wolkeBauen(art: string)
	wolkeWeg()
	local p = W.teil("Wetterwolke")
	p.Transparency = 1
	if art == "sturm" then p.Size = Vector3.new(1, 34, 90) elseif art == "regen" then p.Size = Vector3.new(100, 1, 100) else p.Size = Vector3.new(90, 26, 90) end
	p:SetAttribute("Art", art)
	p.Parent = ordner()
	wolke = p
	if Leistung.stufe >= 2 then
		if art == "sturm" then
			local s = W.strahler(p, "Sandschleier", W.RAUCH, 2.4, 52, 6, W.zahl(9, 15, 19), W.zahl(1, 0.76, 0.8, 1), rgb(206, 164, 108), 0)
			s.EmissionDirection = Enum.NormalId.Right
			s.RotSpeed = NumberRange.new(-24, 24)
			s.Rate = W.menge(26)
			s.Enabled = true
			local k = W.strahler(p, "Sandkoerner", W.SPAN, 1.5, 84, 4, W.zahl(0.2, 0.26, 0.2), W.zahl(0.4, 0.2, 1), rgb(232, 196, 140), 0.2)
			k.EmissionDirection = Enum.NormalId.Right
			k.Orientation = Enum.ParticleOrientation.VelocityParallel
			k.Squash = W.zahl(3, 3)
			k.Rate = W.menge(90)
			k.Enabled = true
		elseif art == "regen" then
			local k = W.strahler(p, "Blechregen", W.SPAN, 1.3, 58, 6, W.zahl(0.34, 0.34), W.zahl(0.1, 0.1, 0.8), rgb(150, 132, 118), 0)
			k.EmissionDirection = Enum.NormalId.Bottom
			k.RotSpeed = NumberRange.new(-500, 500)
			k.Rate = W.menge(44)
			k.Enabled = true
		else
			local k = W.strahler(p, "Aufladung", W.SCHEIN, 2.2, 5, 30, W.zahl(0, 0.3, 0), W.zahl(0, 0.2, 1), rgb(130, 196, 255), 1)
			k.EmissionDirection = Enum.NormalId.Top
			k.Rate = W.menge(26)
			k.Enabled = true
		end
	end
	if art == "sturm" then Ton.anTeil("rk_sturm", p, 0.55, 420, true) end
end
local function wolkeBild(cam: Camera?)
	local p = wolke
	if not p or not cam then return end
	local o = cam.CFrame.Position
	local art = p:GetAttribute("Art")
	if art == "sturm" then
		p.CFrame = CFrame.new(Vector3.new(o.X, math.max(8, o.Y * 0.6 + 4), o.Z) - WIND * 58) * CFrame.Angles(0, math.atan2(-WIND.Z, WIND.X), 0)
	elseif art == "regen" then
		p.CFrame = CFrame.new(o.X, o.Y + 44, o.Z)
	else
		p.CFrame = CFrame.new(o.X, o.Y + 2, o.Z)
	end
end
local ANSAGE: { [string]: { any } } = {
	sturm = { "SANDSTURM", "Kaum Sicht – Türme und Abwehr treffen schlechter", rgb(240, 190, 120) },
	strom = { "EMP-GEWITTER", "Raus aus den blauen Kreisen – der Schlag lähmt", rgb(130, 196, 255) },
	regen = { "SCHROTTREGEN", "Rote Kreise meiden, danach den Schrott holen", rgb(255, 176, 90) },
}
local function wetterEreignis(e: any)
	if e.in_ then
		local a = ANSAGE[e.art]
		if a then ansage(a[1], a[2], a[3], "rk_alarm", 0.85) end
		return
	end
	if e.aus then
		if wetter.soll == e.art then wetter.soll = nil end
		wolkeWeg()
		return
	end
	if not ANSICHT[e.art] then return end
	wetter.soll = e.art
	wolkeBauen(e.art)
	if e.art == "strom" and not e.da then Ton.ton("rk_fern", 0.8, 0.8) elseif e.art == "regen" and not e.da then Ton.ton("rk_steigen", 0.6, 0.4) end
end

-- ---------- Versorgungskiste ----------
local kiste: { marke: Ding?, faellt: Ding?, kommt: boolean? } = {}
local function kisteAufraeumen()
	if kiste.marke then schluss(kiste.marke) end
	if kiste.faellt then schluss(kiste.faellt) end
	kiste.marke, kiste.faellt, kiste.kommt = nil, nil, nil
end
local function kisteMarke(e: any, sek: number)
	if kiste.marke then return end
	local F = Feldbild.INHALT[e.inhalt] or GOLD
	local m = modell("Kistenziel")
	local pos: Vector3 = e.pos
	kranz(m, "Rand", pos, e.r or X.KISTE.r, 0.14, WEISS, 24, 0.6, 0.4)
	scheibe(m, "Flaeche", pos, 2.6, 0.08, F, 0.45, NEON)
	-- Lichtsäule: von überall zu sehen
	local s = W.teil("Lichtsaeule", Enum.PartType.Cylinder, NEON)
	s.Color, s.Transparency = F, 0.72
	s.Size = Vector3.new(120, 2.2, 2.2)
	s.CFrame = CFrame.new(pos + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, PI / 2)
	s.Parent = m
	kiste.marke = ding(sek + 3, m, function(_x: number, jetzt: number)
		local d = 2.2 + math.sin(jetzt * 3) * 0.35
		s.Size = Vector3.new(120, d, d)
	end, function() kiste.marke = nil end)
end
local function kisteFaellt(e: any)
	local m = modell("Fallkiste")
	local b: any = { ort = CFrame.new(e.pos), modell = m, hub = 0, gruppen = {}, fest = {}, lagen = {}, licht = {}, zahl = 0, guete = math.clamp(Leistung.stufe, 1, 3) }
	local x0 = 1 - math.clamp((e.sek or X.KISTE.fall) / X.KISTE.fall, 0, 1)
	local g = Basenbild.werkzeug.gruppe(b, CFrame.new(0, 118, 0))
	Feldbild.kiste(g, e.inhalt)
	-- vier Bremsraketen unter dem Boden
	local flammen = {}
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			g.w(0.9, 0.5, x * 1.8, -0.15, z * 1.8, SCHWARZ, METALL)
			local f = g.kegel(0.95, 3.4, x * 1.8, -2, z * 1.8, ORANGE, NEON, { t = 0.2, r = CFrame.Angles(PI, 0, 0) })
			if f then table.insert(flammen, f) end
		end
	end
	if Leistung.stufe >= 2 then
		local s = W.strahler(g.wurzel, "Bremsrauch", W.RAUCH, 1.8, 14, 24, W.zahl(2, 5, 7), W.zahl(0.3, 0.6, 1), rgb(196, 192, 188), 0)
		s.EmissionDirection = Enum.NormalId.Bottom
		s.Rate = W.menge(26)
		s.Enabled = true
	end
	if Leistung.stufe >= 3 then Basenbild.werkzeug.lampe(g.wurzel, ORANGE, 30, 2) end
	-- Sie steht am Ende noch einen Augenblick still: Die Meldung „gelandet“ und das feste Modell kommen etwas später an
	local sek = math.max(0.1, e.sek or X.KISTE.fall)
	kiste.faellt = ding(sek + 2, m, function(y: number, jetzt: number)
		local x = x0 + (1 - x0) * math.min(1, y * (sek + 2) / sek)
		g.setzen(CFrame.new(0, 118 * (1 - x) ^ 1.45, 0) * CFrame.Angles(math.sin(jetzt * 2.1) * 0.12 * (1 - x), x * 2 * PI, math.cos(jetzt * 1.7) * 0.12 * (1 - x)))
	end, function() kiste.faellt = nil end)
	Ton.ton("rk_zuendung", 1.2, 0.6, e.pos + Vector3.new(0, 30, 0), 260)
end
local function kisteEreignis(e: any)
	if typeof(e.pos) ~= "Vector3" then return end
	local sek = tonumber(e.sek) or 0
	if e.zustand == "ansage" then
		kisteAufraeumen()
		kiste.kommt = true
		kisteMarke(e, sek + X.KISTE.fall)
		ansage("VERSORGUNGSKISTE", X.KISTE_NAMEN[e.inhalt], Feldbild.INHALT[e.inhalt] or GOLD, "kiste", 0.8)
	elseif e.zustand == "fall" then
		kiste.kommt = true
		kisteMarke(e, sek)
		if not kiste.faellt then kisteFaellt(e) end
	elseif e.zustand == "da" then
		local neu = kiste.kommt == true
		kisteAufraeumen()
		if neu then
			Effekte.ring(e.pos + Vector3.new(0, 0.4, 0), rgb(236, 226, 206), 20, 0.6)
			Effekte.truemmer(e.pos + Vector3.new(0, 0.6, 0), rgb(130, 122, 112), true)
			Ton.ton("rk_kistelandung", 0.85, 1, e.pos, 240)
			Ton.ton("rk_dampf", 0.9, 0.5, e.pos, 90)
			ruck(e.pos, 80, 0.5)
		end
		einmal("kiste", "Versorgungskiste: Bleib 4 Sekunden im Kreis stehen", true)
	else
		kisteAufraeumen()
		if e.zustand == "auf" then
			local F = Feldbild.INHALT[e.inhalt] or GOLD
			Effekte.ring(e.pos + Vector3.new(0, 0.5, 0), teamFarbe(e.team), 24, 0.7)
			Effekte.ring(e.pos + Vector3.new(0, 2.4, 0), F, 14, 0.5)
			Effekte.blitzlicht(e.pos + Vector3.new(0, 4, 0), F, 34, 0.5)
			for i = 0, 2 do task.delay(i * 0.09, function() Effekte.funken(e.pos + Vector3.new(0, 2 + i, 0), F, 5) end) end
			Ton.ton("kiste", 1, 0.9, e.pos, 200)
			Ton.ton("rk_dampf", 1.2, 0.6, e.pos, 90)
		else
			Effekte.truemmer(e.pos + Vector3.new(0, 1.5, 0), rgb(80, 84, 94), true)
			Ton.ton("rk_dampf", 0.7, 0.5, e.pos, 90)
		end
	end
end

-- ---------- Kommando in der Welt ----------
local function duesenBild(e: any)
	local figur: Instance? = if typeof(e.wer) == "Instance" then e.wer :: Instance else nil
	local w = figur and figur:FindFirstChild("HumanoidRootPart")
	Effekte.ring(e.pos - Vector3.new(0, 2.4, 0), rgb(255, 190, 110), 12, 0.4)
	Effekte.blitzlicht(e.pos, ORANGE, 20, 0.35)
	Ton.ton("rk_zisch", 0.8, 0.8, e.pos, 150)
	Ton.ton("rk_zuendung", 1.5, 0.4, e.pos, 120)
	if not w or not w:IsA("BasePart") then return end
	-- zwei Flammen am Rücken, solange er fliegt
	local m = modell("Duesenflammen")
	local teile: { { p: Part, s: number } } = {}
	for _, s in { -1, 1 } do
		local f = W.teil("Duesenflamme", nil, NEON)
		f.Color, f.Size, f.Transparency = ORANGE, Vector3.new(0.7, 2.6, 0.7), 0.15
		Form.netz(f, "kegel")
		f.Parent = m
		table.insert(teile, { p = f, s = s :: number })
	end
	local r: ParticleEmitter? = nil
	if Leistung.stufe >= 2 then
		local e2 = W.strahler(teile[1].p, "Duesenrauch", W.RAUCH, 0.9, 12, 18, W.zahl(0.9, 2.2, 3), W.zahl(0.3, 0.6, 1), rgb(210, 204, 198), 0)
		e2.EmissionDirection = Enum.NormalId.Top
		e2.Rate = W.menge(34)
		e2.Enabled = true
		r = e2
	end
	ding(0.75, m, function(x: number, jetzt: number)
		if not w.Parent then return end
		if r and x > 0.75 then r.Enabled = false end
		for _, t in teile do
			local lang = (1 - x) * (0.9 + 0.2 * math.sin(jetzt * 60 + t.s))
			t.p.Size = Vector3.new(0.7, 2.6, 0.7)
			t.p.CFrame = w.CFrame * CFrame.new(t.s * 0.6, -1.2 - 1.3 * lang, 0.9) * CFrame.Angles(PI - 0.3, 0, 0)
			t.p.Transparency = 0.15 + 0.85 * x * x
		end
	end)
end
local function feldBild(e: any)
	local K = X.KOM[2]
	local pos = amBoden(e.pos)
	local m = modell("Reparaturfeld")
	local F = teamFarbe(e.team)
	scheibe(m, "Flaeche", pos, K.r, 0.07, GRUEN, 0.8)
	local rand = kranz(m, "Rand", pos, K.r, 0.16, F, if Leistung.stufe >= 2 then 24 else 16, 0.7, 0.4)
	-- Kasten mit vier Schweißarmen, die sich drehen
	local w = W.teil("Kasten", nil, METALL)
	w.Color, w.Size = rgb(96, 104, 120), Vector3.new(1.7, 1.2, 1.7)
	w.CFrame = CFrame.new(pos + Vector3.new(0, 0.7, 0))
	w.Parent = m
	local licht = W.teil("Kastenlicht", nil, NEON)
	licht.Color, licht.Size, licht.CFrame = GRUEN, Vector3.new(1.76, 0.3, 1.76), w.CFrame
	licht.Parent = m
	local arme = {}
	for i = 1, 4 do
		local unten, oben = W.teil("Arm", nil, METALL), W.teil("Arm", nil, METALL)
		unten.Color, unten.Size = rgb(206, 216, 232), Vector3.new(0.34, 2.2, 0.34)
		oben.Color, oben.Size = ROT, Vector3.new(0.26, 0.26, 2.2)
		local spitze = W.teil("Schweissglut", Enum.PartType.Ball, NEON)
		spitze.Color, spitze.Size = rgb(255, 244, 200), Vector3.new(0.4, 0.4, 0.4)
		unten.Parent, oben.Parent, spitze.Parent = m, m, m
		if Leistung.stufe >= 2 then
			local f = W.strahler(spitze, "Schweissfunken", W.SCHEIN, 0.5, 11, 60, W.zahl(0.24, 0.05), W.zahl(0, 1), rgb(255, 226, 150), 1)
			W.striche(f, 2)
			f.Acceleration = Vector3.new(0, -30, 0)
			f.Rate = W.menge(14)
			f.Enabled = true
		end
		arme[i] = { u = unten, o = oben, s = spitze, w = i * PI / 2 }
	end
	Ton.anTeil("rk_summen", w, 0.4, 70, true)
	Ton.ton("rk_knistern", 1.2, 0.5, pos, 70)
	ding(K.sek, m, function(x: number, jetzt: number)
		local auf = math.min(1, x * 8, (1 - x) * 8)
		for _, a in arme do
			local c = CFrame.new(pos) * CFrame.Angles(0, a.w + jetzt * 1.7, 0)
			local h = 0.6 + 1.5 * auf
			a.u.CFrame = c * CFrame.new(0, h, -0.75) * CFrame.Angles(-0.25, 0, 0)
			a.o.CFrame = c * CFrame.new(0, h + 0.75, -1.9) * CFrame.Angles(-0.45 - 0.2 * math.sin(jetzt * 7 + a.w), 0, 0)
			a.s.CFrame = a.o.CFrame * CFrame.new(0, 0, -1.15)
		end
		for i, p in rand do p.Transparency = if (i / #rand + jetzt * 0.5) % 0.5 < 0.25 then 0 else 0.45 end
	end)
end
local function drohne(e: any)
	local m = modell("Aufklaerer")
	local w = W.teil("Drohne", Enum.PartType.Ball, METALL)
	w.Color, w.Size = rgb(120, 128, 146), Vector3.new(1.7, 1.7, 1.7)
	w.Parent = m
	local teile: { { p: Part, c: CFrame, dreh: boolean } } = {}
	local function an(groesse: Vector3, c: CFrame, farbe: Color3, mat: Enum.Material?, form: Enum.PartType?, dreht: boolean?)
		local p = W.teil("Drohnenteil", form, mat or METALL)
		p.Color, p.Size = farbe, groesse
		p.Parent = m
		table.insert(teile, { p = p, c = c, dreh = dreht == true })
	end
	an(Vector3.new(0.9, 0.9, 0.9), CFrame.new(0, -0.2, -0.6), rgb(255, 60, 50), NEON, Enum.PartType.Ball)
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			an(Vector3.new(1.5, 0.2, 0.24), CFrame.new(x * 1.1, 0.35, z * 0.7) * CFrame.Angles(0, -math.atan2(z * 0.7, x * 1.1), 0), rgb(46, 52, 68))
			an(Vector3.new(1.5, 0.08, 0.2), CFrame.new(x * 1.7, 0.66, z * 1.1), rgb(206, 216, 232), nil, nil, true)
		end
	end
	local F = teamFarbe(e.team)
	Ton.ton("rk_servo", 1.2, 0.6, e.pos, 120)
	local wellen = 0
	ding(X.KOM[3].sek, m, function(x: number, jetzt: number)
		local hoch = 11 * math.min(1, x * 6) * math.min(1, (1 - x) * 7)
		local c = CFrame.new(e.pos + Vector3.new(0, hoch, 0)) * CFrame.Angles(0, jetzt * 1.4, 0)
		w.CFrame = c
		for i, t in teile do t.p.CFrame = c * t.c * (if t.dreh then CFrame.Angles(0, jetzt * 30 + i, 0) else CFrame.new()) end
		-- Suchwellen über den Boden, so weit wie sie wirklich reicht
		if x * X.KOM[3].sek >= wellen * 2 and wellen < 3 then
			wellen += 1
			Effekte.ring(amBoden(e.pos) + Vector3.new(0, 0.6, 0), F, X.KOM[3].weit * 2, 1.2)
		end
	end)
end
-- Gegner durch Wände: eine Umrandung je Figur, höchstens acht
local gezeigt: { [Instance]: Ding } = {}
local function sehen(e: any)
	if type(e.wer) ~= "table" then return end
	local n = 0
	for _, figur in e.wer do
		if typeof(figur) ~= "Instance" or not figur.Parent or n >= 8 then continue end
		n += 1
		local alt = gezeigt[figur]
		if alt then schluss(alt) end
		local h = Instance.new("Highlight")
		h.Name = "Gesehen"
		h.Adornee = figur
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		h.FillColor, h.OutlineColor = ROT, WEISS
		h.FillTransparency, h.OutlineTransparency = 0.55, 0.05
		h.Parent = ordner()
		gezeigt[figur] = ding(tonumber(e.sek) or 5, h, function(x: number)
			local aus = math.clamp((x - 0.8) / 0.2, 0, 1)
			h.FillTransparency, h.OutlineTransparency = 0.55 + 0.45 * aus, 0.05 + 0.95 * aus
		end, function() gezeigt[figur] = nil end)
	end
	if e.art == "funk" and n > 0 then
		Ton.ton("rk_servo", 1.6, 0.25)
		einmal("funk", "Euer Funkturm zeigt Gegner durch die Wände und macht Raketen 10 % billiger", true)
	end
end

-- ---------- Sprungdüse: die eigene Figur ----------
-- Der Server hat das Ziel geprüft und die Geschwindigkeit ausgerechnet; bewegen darf die eigene Figur nur dieser Rechner
local schub: { v: Vector3, bis: number, ab: number, wurzel: BasePart, hum: Humanoid? }? = nil
local function abheben(e: any)
	local figur = spieler.Character
	local w = figur and figur:FindFirstChild("HumanoidRootPart")
	if not figur or not w or not w:IsA("BasePart") or typeof(e.v) ~= "Vector3" then return end
	local hum = figur:FindFirstChildOfClass("Humanoid")
	if hum then pcall(function() hum:ChangeState(Enum.HumanoidStateType.Freefall) end) end
	w.AssemblyLinearVelocity = Vector3.new(e.v.X, tonumber(e.hoch) or 0, e.v.Z)
	schub = { v = e.v, ab = os.clock(), bis = os.clock() + (tonumber(e.sek) or 0.8), wurzel = w, hum = hum }
	Effekte.beben = math.min(1, Effekte.beben + 0.2)
end
local function schubBild()
	local s = schub
	if not s then return end
	local jetzt = os.clock()
	if jetzt > s.bis or not s.wurzel.Parent or (s.hum and s.hum.Health <= 0) or (jetzt - s.ab > 0.25 and s.hum and s.hum.FloorMaterial ~= Enum.Material.Air) then
		schub = nil
		return
	end
	local y = s.wurzel.AssemblyLinearVelocity.Y
	s.wurzel.AssemblyLinearVelocity = Vector3.new(s.v.X, y, s.v.Z)
end

-- ---------- Anzeige: Kommando-Knopf ----------
local ART = { { "rk_duese", "DÜSE" }, { "rk_feld", "REPARIEREN" }, { "rk_blick", "SPÄHEN" } }
local knopf: any = nil
local K: any = { bis = 0, laden = X.KOM.laden, nr = 1, fertig = false }
M.knopf = K
local lebt = false
local function imMatch(): boolean
	local s = Gui and Gui.stand
	return s ~= nil and s.modus == "rk" and s.phase == "spiel" and s.mehr ~= nil and s.mehr.art == "rk"
end
function M.ausloesen()
	if not imMatch() or not lebt or Lenkbild.an or Basismenue.kernWeg or not K.da then return end
	if os.clock() < K.bis then
		Ton.spiele("leer")
		return
	end
	local cam = workspace.CurrentCamera
	local v = if cam then cam.CFrame.LookVector else Vector3.new(0, 0, -1)
	K.bis = os.clock() + 0.4 -- bis die Antwort des Servers da ist
	Aktion:FireServer("mehr", "kom", math.atan2(v.X, v.Z))
end
local function knopfPlatz()
	if not knopf then return end
	local klein = Hud.klein
	local v = if workspace.CurrentCamera then workspace.CurrentCamera.ViewportSize else Vector2.new(1280, 720)
	local seite: number, pos: UDim2
	if Gui.touch then
		if math.min(v.X, v.Y) >= 600 then seite, pos = 64, UDim2.new(1, -304, 1, -228) else seite, pos = 56, UDim2.new(1, -206, 1, -162) end
		knopf.AnchorPoint = Vector2.new(1, 1)
	else
		seite, pos = if klein then 42 else 54, UDim2.new(0.5, 0, 1, if klein then -42 else -46) -- über der XP-Leiste
		knopf.AnchorPoint = Vector2.new(0.5, 1)
	end
	if knopf.Position ~= pos then knopf.Position = pos end
	if knopf.Size.X.Offset ~= seite then
		knopf.Size = UDim2.fromOffset(seite, seite)
		Glas.groesse(knopf, seite)
	end
end
local function knopfBauen()
	local hud = Gui.schrottText.Parent
	local b = Werk.neu("TextButton", { Name = "Kommando", Text = "", Visible = false, ZIndex = 3, Selectable = false }, hud)
	knopf = b
	Glas.taste(b, ART[1][1], ART[1][2], nil)
	b.Activated:Connect(M.ausloesen)
	K.dunkel = Werk.neu("Frame", { Name = "Laden", BackgroundColor3 = rgb(10, 12, 18), BackgroundTransparency = 0.38, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 4 }, b)
	Werk.kreis(K.dunkel)
	local ring = Werk.neu("Frame", { Name = "Uhr", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -2, 1, -2), ZIndex = 5 }, b)
	K.ring, K.verlauf = Glas.ring(ring, 3, Glas.AKZENT)
	K.zahl = Werk.text(b, "", UDim2.fromScale(0, 0.28), UDim2.fromScale(1, 0.44), 20, WEISS, 6)
	K.zahl:SetAttribute("Fest", true)
	-- PC: die Taste; Controller: Steuerkreuz, rechter Arm leuchtet
	K.taste = Werk.text(b, "F", UDim2.new(1, -13, 0, -5), UDim2.fromOffset(18, 18), 12, WEISS, 7)
	K.taste.BackgroundTransparency, K.taste.BackgroundColor3 = 0.1, Glas.AKZENT
	K.taste:SetAttribute("Fest", true)
	Werk.rund(K.taste, 4)
	K.pad = Werk.neu("Frame", { Name = "Steuerkreuz", BackgroundTransparency = 1, Position = UDim2.new(1, -13, 0, -6), Size = UDim2.fromOffset(20, 20), Visible = false, ZIndex = 7 }, b)
	for i, r: any in { { 6, 0, 8, 20 }, { 0, 6, 20, 8 }, { 7, 1, 6, 7 }, { 1, 7, 7, 6 }, { 7, 12, 6, 7 }, { 12, 7, 7, 6 } } :: { any } do
		local arm = Werk.neu("Frame", { BackgroundColor3 = if i <= 2 then Werk.BG elseif i == 6 then Glas.AKZENT else WEISS, BackgroundTransparency = if i <= 2 or i == 6 then 0 else 0.55, BorderSizePixel = 0, Position = UDim2.fromOffset(r[1], r[2]), Size = UDim2.fromOffset(r[3], r[4]), ZIndex = if i <= 2 then 7 else 8 }, K.pad)
		Werk.rund(arm, 2)
	end
	Hud.teile.kommando = b
	knopfPlatz()
end
local function knopfBild(jetzt: number)
	local an = K.da == true and imMatch() and lebt and not Gui.menuOffen and not Lenkbild.an and not Basismenue.kernWeg
		and not (Hud.handy and Ansage.karte.Visible) -- am Handy reicht die Startkarte (4 s) bis hierher; das Kommando lädt dann ohnehin noch
	if not knopf then
		if not an then return end
		knopfBauen()
	end
	if knopf.Visible ~= an then
		knopf.Visible = an
		if an then knopfPlatz() end
		Hud.platzNeu()
	end
	if not an then return end
	local womit = Gui.eingabe()
	local t, p = womit == "tastatur", womit == "pad"
	if K.taste.Visible ~= t then K.taste.Visible = t end
	if K.pad.Visible ~= p then K.pad.Visible = p end
	local art = ART[K.nr] or ART[1]
	Glas.wechseln(knopf, art[1], art[2])
	local rest = math.max(0, K.bis - jetzt)
	local voll = rest <= 0
	if voll ~= K.fertig then
		K.fertig = voll
		K.dunkel.Visible, K.zahl.Visible = not voll, not voll
		if voll then
			Werk.plopp(knopf, 0.3, 1.18)
			Ton.spiele("aufgabe")
		end
	end
	local zahl = tostring(math.ceil(rest))
	if K.zahl.Text ~= zahl then
		K.zahl.Text = zahl
		knopfPlatz()
	end
	if K.verlauf then
		local x = if voll then 1 else math.clamp(1 - rest / K.laden, 0, 1)
		if math.abs(x - (K.x or -1)) > 0.01 then
			K.x = x
			K.verlauf.Rotation = -90
			K.verlauf.Transparency = if x >= 0.99 then NumberSequence.new(0) elseif x <= 0.01 then NumberSequence.new(1)
				else NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(x, 0), NumberSequenceKeypoint.new(math.min(0.999, x + 0.005), 1), NumberSequenceKeypoint.new(1, 1) })
		end
	end
end

-- ---------- Anzeige: was gerade los ist ----------
-- Kleine Glastafeln unter dem Punkteband: Wetter, Kiste, Notstrom, halber Preis. Kommt eine große Ansage, machen sie ihr Platz
type Tafel = { f: any, bild: any, name: any, zahl: any, art: string?, uhr: string? }
local reihe: any, reihenLage: any = nil, nil
local tafeln: { Tafel } = {}
local zeigt: { { art: string, name: string, bis: number?, da: boolean?, wert: string?, farbe: Color3 } } = {} -- da: läuft schon („noch 12 s“), sonst kommt es erst („in 12 s“)
M.zeigt = zeigt
local function tafelnBauen()
	reihe = Werk.neu("Frame", { Name = "Lage", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(560, 30), ZIndex = 3 }, Gui.schrottText.Parent)
	reihenLage = Werk.neu("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, reihe)
	Hud.imWeg.rkLage = { rang = 3, o = reihe }
	for i = 1, 3 do
		local f = Werk.neu("Frame", { Name = "Tafel" .. i, LayoutOrder = i, Visible = false, ZIndex = 3 }, reihe)
		Glas.tafel(f, 10, Glas.AKZENT)
		local bild = Werk.neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(0, 22, 1, 0), ZIndex = 4 }, f)
		local name = Werk.text(f, "", UDim2.fromOffset(31, 0), UDim2.new(1, -101, 1, 0), 14, WEISS, 4, true)
		local zahl = Werk.text(f, "", UDim2.new(1, -69, 0, 0), UDim2.new(0, 62, 1, 0), 14, GOLD, 4)
		zahl:SetAttribute("Fest", true)
		tafeln[i] = { f = f, bild = bild, name = name, zahl = zahl, art = nil }
	end
end
local function tafelnBild(jetzt: number)
	-- am Handy läge die Reihe quer über Titel und Schließen-Knopf des Basis-Menüs
	local an = #zeigt > 0 and imMatch() and not Gui.menuOffen and not (Basismenue.offen and (Hud.klein or Gui.touch)) and not Ansage.slot.Visible and not Ansage.karte.Visible and not Lenkbild.an and not Basismenue.kernWeg
	if not reihe then
		if not an then return end
		tafelnBauen()
	end
	if reihe.Visible ~= an then
		reihe.Visible = an
		Hud.platzNeu()
	end
	if not an then return end
	local klein = Hud.klein
	local zahl = math.min(#zeigt, if klein then 2 else 3)
	local breit = if klein then 208 else 236 -- „Versorgungskiste“ und „noch 44 s“ passen nebeneinander
	local mitte, oben, hoch = 0.5, if klein then 58 else 84, if klein then 24 else 30
	local neben = true
	local pos = UDim2.new(mitte, 0, 0, oben)
	if Hud.handy then
		-- zwischen Leiste und Knöpfen; zwei nebeneinander, wo sie hinpassen, sonst untereinander
		hoch = 22
		local l, r = Hud.frei(57, 57 + hoch, 3)
		neben = r - l >= zahl * (breit + 6) - 6
		if not neben then l, r = Hud.frei(57, 57 + zahl * (hoch + 2), 3) end
		local ganz = if neben then zahl * (breit + 6) - 6 else breit
		pos = UDim2.fromOffset(math.floor(Hud.mitteIn(l, r, ganz)), 57)
	end
	local gr = if neben then UDim2.fromOffset(zahl * (breit + 6) - 6, hoch) else UDim2.fromOffset(breit, zahl * (hoch + 2) - 2)
	if reihe.Position ~= pos or reihe.Size ~= gr then
		reihe.Position, reihe.Size = pos, gr
		reihenLage.FillDirection = if neben then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
		reihenLage.Padding = UDim.new(0, if neben then 6 else 2)
		Hud.platzNeu()
	end
	local n = 0
	for i, t in tafeln do
		local z = zeigt[i]
		local da = z ~= nil and (not klein or i <= 2)
		if t.f.Visible ~= da then t.f.Visible = da end
		if not z or not da then continue end
		n += 1
		if t.f.Size.X.Offset ~= breit or t.f.Size.Y.Offset ~= hoch then t.f.Size = UDim2.fromOffset(breit, hoch) end
		if t.art ~= z.art then
			t.art = z.art
			for _, c in t.bild:GetChildren() do c:Destroy() end
			Glas.symbol(t.bild, z.art, if klein then 17 else 20, WEISS, 5)
		end
		if t.name.Text ~= z.name then t.name.Text = z.name end
		-- Wort und Farbe: „in 12 s“ kommt es, „noch 12 s“ ist es da
		local uhr = if z.bis then (if z.da then "noch " else "in ") .. math.max(0, math.ceil(z.bis - jetzt)) .. " s" else z.wert or ""
		if t.uhr ~= uhr .. S.sprache then
			t.uhr = uhr .. S.sprache
			t.zahl.Text = if z.bis then S.t(uhr) else uhr
		end
		if t.zahl.TextColor3 ~= z.farbe then t.zahl.TextColor3 = z.farbe end
	end
end

-- ---------- Schnittstelle ----------
function M.start(gui: any)
	M.gui = gui
	Gui = gui
	RunService.Heartbeat:Connect(schubBild)
end

-- Alles auf Anfang: Match vorbei, andere Spielart, Lobby
function M.allesWeg()
	for i = #dinge, 1, -1 do
		local d = dinge[i]
		if d then schluss(d) end
	end
	kisteAufraeumen()
	if wolke then
		wolke:Destroy()
		wolke = nil
	end
	wetter.soll = nil
	schub = nil
	table.clear(zeigt)
end
-- sofort und ohne Übergang (Karte wechselt)
function M.sofort()
	M.allesWeg()
	if wetter.art then luft(nil, 0) end
	wetter.art, wetter.ist = nil, 0
	if filter then
		filter:Destroy()
		filter = nil
	end
end

local abseits = false -- wartet untätig in der Lobby: kein Wetter, keine Ansagen; beim Zurückkommen gilt wieder, was gerade läuft
function M.stand(_vor: any, s: any)
	local dabei = type(s) == "table" and s.modus == "rk" and s.phase == "spiel" and not s.untaetig
	local m = if dabei then s.mehr else nil
	local zurueck = abseits and dabei
	abseits = type(s) == "table" and s.untaetig == true
	table.clear(zeigt)
	if not m or m.art ~= "rk" then
		K.da = false
		if not dabei then
			if #dinge > 0 or wetter.soll or wolke then M.allesWeg() end
			if type(s) == "table" and s.phase ~= "ende" and wetter.art then M.sofort() end
		end
		return
	end
	if zurueck then
		if m.wetter and m.wetter.rest then wetterEreignis({ art = m.wetter.art, da = true }) end
		if m.ueber then wetter.soll = "ueber" end
	end
	local jetzt = os.clock()
	local k = m.kom
	K.da = k ~= nil
	if k then
		K.nr = k.nr
		local bis = jetzt + k.laden
		if math.abs(bis - K.bis) > 0.6 then K.bis = bis end
	end
	if m.ueber then table.insert(zeigt, { art = "rk_ueber", name = "Überstunde", wert = "+50 %", farbe = rgb(255, 120, 104) }) end
	if m.wetter then
		local a = m.wetter
		table.insert(zeigt, { art = "rk_" .. a.art, name = X.WETTER_NAMEN[a.art], bis = jetzt + (a.rest or a.in_ or 0), da = a.rest ~= nil, farbe = if a.rest then ANSAGE[a.art][3] else GRUEN })
	end
	if m.kiste then table.insert(zeigt, { art = "rk_kiste", name = "Versorgungskiste", bis = jetzt + m.kiste.rest, da = m.kiste.zustand == "da", farbe = if m.kiste.zustand == "da" then GOLD else GRUEN }) end
	if m.strom ~= nil and s.rk and m.strom == s.rk.team then table.insert(zeigt, { art = "rk_not", name = "Notstrom", wert = "+4", farbe = ORANGE }) end
	if m.halb then table.insert(zeigt, { art = "basis", name = "Halber Preis", wert = "50 %", farbe = GRUEN }) end
	-- Zum ersten Mal geladen: Was macht der neue Knopf? (früher gesagt, drückte man ihn und nichts geschah; ein anderes Kommando hat man selbst gewählt)
	if k and k.nr == 1 and k.laden <= 0 and lebt and not Ansage.karte.Visible and not erklaert.kommando then
		local womit = Gui.eingabe()
		einmal("kommando", if womit == "pad" then "Sprungdüse bereit: Steuerkreuz rechts, und du springst weit nach vorn"
			elseif womit == "touch" then "Sprungdüse bereit: Tippe auf DÜSE und spring weit nach vorn"
			else "Sprungdüse bereit: Mit F springst du weit nach vorn", true)
	end
end

local EREIGNIS: { [string]: (any) -> () } = {
	rk_ware = Kaufbau.ereignis, -- Waren aus shared/RkWaren.luau
	rk_kreis = function(e)
		warnkreis(e)
		if e.art == "regen" then klumpen(amBoden(e.pos), tonumber(e.sek) or 1.5) end
	end,
	rk_strom = function(e) schlag(amBoden(e.pos), e.r) end,
	rk_fall = function(e) aufschlag(amBoden(e.pos)) end,
	rk_wetter = wetterEreignis,
	rk_kiste = kisteEreignis,
	rk_nebel = function(e) Raketenbild.rauch(e.pos, e.r, e.sek) end,
	rk_netz = function(e)
		local p = e.pos + Vector3.new(0, 16, 0)
		Effekte.explosion(p, 5)
		Effekte.ring(p, WEISS, 16, 0.5)
		Effekte.funken(p, rgb(214, 224, 240), 4)
		Ton.ton("rk_abfang", 0.8, 0.9, p, 280)
		Ton.ton("rk_klack", 0.6, 0.9, p, 220)
	end,
	rk_stufe = function(e)
		local F = teamFarbe(e.team)
		for i = 0, 2 do task.delay(i * 0.18, function() Effekte.ring(e.pos + Vector3.new(0, 0.6 + i * 5, 0), F, 34 - i * 6, 0.7) end) end
		Effekte.blitzlicht(e.pos + Vector3.new(0, 14, 0), F, 50, 0.6)
		Ton.ton("rk_kistelandung", 0.7, 0.9, e.pos, 260)
		Ton.ton("rk_lift", 1.1, 0.6, e.pos, 160)
	end,
	rk_sehen = sehen,
	rk_schub = abheben,
	rk_kom = function(e) if e.art == "duese" then duesenBild(e) elseif e.art == "feld" then feldBild(e) else drohne(e) end end,
	rk_nicht = function(e)
		K.bis = math.min(K.bis, os.clock())
		Ton.spiele("leer")
		if e.grund == "platz" then Gui.meldung("Dort kannst du nicht landen", false) end
	end,
	rk_not = function(e)
		Effekte.ring(e.pos + Vector3.new(0, 0.6, 0), ORANGE, 40, 0.9)
		Ton.ton("rk_alarm", 0.7, 0.6, e.pos + Vector3.new(0, 12, 0), 260, Ton.effekte)
	end,
	rk_ueber = function(e)
		wetter.soll = "ueber"
		if not e.da then ansage("ÜBERSTUNDE", "60 s: keine Schilde, jeder Treffer am Kern zählt 1,5-fach", rgb(255, 96, 80), "rk_sirene", 1) end
	end,
	rk_ende = function(_e) M.allesWeg() end,
}
M.EREIGNIS = EREIGNIS
function M.effekt(art: any, e: any)
	if abseits and art ~= "rk_ende" then return end
	local f = if type(art) == "string" then EREIGNIS[art] else nil
	if f and type(e) == "table" then f(e) end
end

function M.taste(k: Enum.KeyCode): boolean
	if k ~= Enum.KeyCode.F and k ~= Enum.KeyCode.DPadRight then return false end
	if not imMatch() or Lenkbild.an then return false end
	if k == Enum.KeyCode.DPadRight and Basismenue.offen then return false end
	M.ausloesen()
	return true
end

function M.bild(dt: number, cam: Camera?, wurzel: BasePart?)
	local jetzt = os.clock()
	lebt = wurzel ~= nil
	if #dinge > 0 then dingeBild(jetzt) end
	if wetter.art or wetter.soll then wetterBild(dt) end
	if wolke then wolkeBild(cam) end
	knopfBild(jetzt)
	tafelnBild(jetzt)
end

return M
