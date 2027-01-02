--!strict
-- Raketenkrieg: das Basis-Menü am Bildrand. Die schmale Leiste ist im Match immer da: eigener Schrott, der Knopf zum Kaufen (die Zahl daran sagt, wie viel
-- man sich gerade leisten kann) und die beste Rakete, die bereit ist. Ein Druck auf „Kaufen“ (Taste B, Steuerkreuz runter, Knopf BASIS) klappt an
-- derselben Stelle das Fenster auf; das Spiel läuft daneben weiter, laufen geht auch.
-- Aufbau: oben immer Schrott, Kern und Basis-Stufe. Darunter sechs Reiter; ganz vorn „Empfohlen“ mit höchstens vier Käufen, die jetzt sinnvoll sind.
-- Links kurze Kacheln (Bild, Name, Preis, Stufe), rechts EIN großes Feld für die gewählte Ware: was sie tut, jetzt und danach, ein großer Knopf –
-- und darauf der Grund, warum es gerade nicht geht. Was geht, steht vorn; was nicht geht, gedimmt dahinter; Fertiges als kleine Bilder am Ende.
-- Bedienung: Kachel wählt, großer Knopf kauft. Tasten 1 bis 9 und 0 kaufen sofort, Q wechselt den Reiter. Controller: Steuerkreuz wählt, A kauft,
-- X baut aus, LB und RB wechseln den Reiter, Y das Ziel, B schließt.
-- Ob ein Kauf geht, sagt immer der Server (s.rk.warum). Geändert wird nur, was sich mit einem neuen Stand wirklich ändert; je Bild rechnet hier nichts.
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local CAS = game:GetService("ContextActionService")
local RD: any = require(RS.Shared.RaketenDaten)
local RkAlle = require(RS.Shared.RkAlle)
local R = require(RS.Shared.Regeln)
local X = require(RS.Shared.RkZusatz)
local Wa = require(RS.Shared.RkWaren)
local Netz = require(RS.Shared.Netz)
local Glas = require(script.Parent.Glas)
local Werk = require(script.Parent.Werk)
local Hud = require(script.Parent.Hud)
local Ton = require(script.Parent.Ton)
local Buehne = require(script.Parent.Buehne)
local PerkBild = require(script.Parent.PerkBild)
local Lenkbild = require(script.Parent.Lenkbild)
local Kaufbau = require(script.Parent.Kaufbau)
local Raketenbild = require(script.Parent.Raketenbild)

local B = {}
B.offen = false
local RATEN = 6 -- das Abteil „Empfohlen“: steht vorn, hat aber die letzte Nummer, damit die anderen ihre behalten
B.abteil = RATEN -- 1 Raketen, 2 Verteidigung, 3 Luftabwehr, 4 Versorgung, 5 Verbesserungen, 6 Empfohlen
B.wahl = 1 -- gewählte Ware: Platz in ABTEILE[…].zeilen
local neu, rund, zahl = Werk.neu, Werk.rund, Hud.zahl
local rgb = Color3.fromRGB
local WEISS, GRAU, ROT, GRUEN = Werk.WEISS, rgb(224, 232, 247), Glas.AKZENT, Werk.GRUEN -- (Nebenschrift heller als sonst: Sie steht auf klarem Glas)
local GRUEN_TIEF = rgb(30, 166, 88) -- Knopf „Kaufen“
local GOLD = rgb(255, 210, 58) -- Schrott, wie überall im Raketenkrieg
local DUNKEL, STAHL, HELL, GLUT, NEON, METALL = rgb(46, 52, 68), rgb(150, 162, 186), rgb(206, 216, 232), rgb(255, 96, 40), Enum.Material.Neon, Enum.Material.Metal
local Aktion = Netz.holen("Aktion")
local Gui: any = nil

-- ---------- Zeichnungen für die Leiste (wie die Tasten in Glas.luau) ----------
Glas.ZEICHEN.wehr = { { "b", 0.5, 0.93, 0.8, 0.12, 0, 0.3 }, { "b", 0.5, 0.78, 0.3, 0.24, 0, 0.1 }, { "b", 0.36, 0.52, 0.5, 0.36, 0, 0.2 }, { "x", 0.3, 0.5, 0.18, 0.1, 0, 0.3 }, { "b", 0.76, 0.43, 0.46, 0.1, -8, 0.2 }, { "b", 0.76, 0.6, 0.46, 0.1, -8, 0.2 }, -- Zwillingsgeschütz
	{ "b", 0.96, 0.4, 0.09, 0.17, -8, 0.2 }, { "b", 0.96, 0.57, 0.09, 0.17, -8, 0.2 }, { "b", 0.2, 0.24, 0.05, 0.24 }, { "b", 0.2, 0.13, 0.3, 0.07, -24, 0.5 } } :: any
Glas.ZEICHEN.ausbau = { { "s", 0.5, 0.16, 0.44, 0.34 }, { "b", 0.5, 0.52, 0.44, 0.4, 0, 0.04 }, { "x", 0.5, 0.4, 0.44, 0.05 }, { "x", 0.5, 0.56, 0.2, 0.2, 0, 0.5 }, { "b", 0.5, 0.56, 0.09, 0.09, 0, 0.5 }, { "b", 0.5, 0.79, 0.54, 0.1, 0, 0.2 }, -- Sprengkopf im Schraubstock
	{ "b", 0.13, 0.55, 0.16, 0.5, 0, 0.15 }, { "b", 0.87, 0.55, 0.16, 0.5, 0, 0.15 }, { "b", 0.24, 0.55, 0.1, 0.16 }, { "b", 0.76, 0.55, 0.1, 0.16 }, { "b", 0.5, 0.94, 0.96, 0.11, 0, 0.3 } } :: any
Glas.ZEICHEN.radar = { { "b", 0.42, 0.36, 0.78, 0.3, 40, 0.5 }, { "x", 0.5, 0.27, 0.66, 0.2, 40, 0.5 }, { "b", 0.66, 0.24, 0.3, 0.07, -50, 0.3 }, { "b", 0.77, 0.12, 0.15, 0.15, 0, 0.5 }, { "b", 0.42, 0.68, 0.12, 0.34 }, { "b", 0.42, 0.9, 0.66, 0.13, 0, 0.3 } } :: any -- Schüssel
Glas.ZEICHEN.versorgung = { { "b", 0.5, 0.6, 0.92, 0.62, 0, 0.12 }, { "x", 0.5, 0.46, 0.92, 0.06 }, { "b", 0.5, 0.22, 0.4, 0.18, 0, 0.3 }, { "x", 0.5, 0.25, 0.24, 0.12, 0, 0.2 }, { "x", 0.5, 0.5, 0.2, 0.24, 0, 0.2 }, { "b", 0.5, 0.52, 0.1, 0.12, 0, 0.3 } } :: any -- Werkzeugkiste
Glas.ZEICHEN.schrott = { { "b", 0.5, 0.5, 0.74, 0.74, 0, 0.18 }, { "b", 0.5, 0.5, 0.74, 0.74, 45, 0.18 }, { "x", 0.5, 0.5, 0.36, 0.36, 0, 0.5 }, { "x", 0.8, 0.24, 0.2, 0.09, -40 } } :: any -- verbogene Mutter

Glas.ZEICHEN.liste = { { "b", 0.5, 0.55, 0.76, 0.86, 0, 0.12 }, { "b", 0.5, 0.12, 0.34, 0.16, 0, 0.3 }, { "x", 0.5, 0.2, 0.44, 0.05, 0, 0.5 }, -- Klemmbrett mit drei Aufträgen
	{ "x", 0.27, 0.38, 0.13, 0.13, 0, 0.25 }, { "x", 0.61, 0.38, 0.38, 0.08, 0, 0.5 }, { "x", 0.27, 0.59, 0.13, 0.13, 0, 0.25 }, { "x", 0.61, 0.59, 0.38, 0.08, 0, 0.5 }, { "x", 0.27, 0.8, 0.13, 0.13, 0, 0.25 }, { "x", 0.61, 0.8, 0.38, 0.08, 0, 0.5 } } :: any

-- ---------- Kleine Modelle: Bauwerke und Verbesserungen (Raketen gibt es schon, Raketenbild.zeichnen) ----------
local function grad(x: number?, y: number?, z: number?): CFrame
	return CFrame.Angles(math.rad(x or 0), math.rad(y or 0), math.rad(z or 0))
end
local function sockel(t: any, b: number)
	t.q(b, 0.4, b, 0, -2, 0, DUNKEL, METALL)
	t.q(b * 0.86, 0.3, b * 0.86, 0, -1.7, 0, STAHL, METALL)
	t.q(b * 0.6, 0.12, 0.08, 0, -1.7, b * 0.44, ROT, NEON)
end
local function nieten(t: any, r: number, y: number, n: number)
	for i = 1, n do
		local w = i / n * 6.283
		t.k(0.2, math.cos(w) * r, y, math.sin(w) * r, HELL, METALL)
	end
end
local MODELL: { [string]: (any) -> () } = {
	tur = function(t)
		sockel(t, 3.4)
		t.z(1.7, 0.9, 0, -1.2, 0, DUNKEL, "y", METALL)
		nieten(t, 0.85, -0.8, 8)
		t.q(1.9, 1.3, 2.1, 0, 0.1, -0.2, STAHL, METALL)
		t.w(1.9, 0.6, 1.1, 0, 1.05, -0.4, ROT, METALL)
		t.q(2.1, 0.22, 2.2, 0, -0.42, -0.2, DUNKEL, METALL)
		for _, s in { -1, 1 } do
			t.z(0.42, 2.6, 0.52 * s, 0.2, 1.7, DUNKEL, "z", METALL)
			t.z(0.6, 0.55, 0.52 * s, 0.2, 2.6, HELL, "z", METALL)
			t.k(0.3, 0.52 * s, 0.2, 2.88, GLUT, NEON)
			t.q(0.4, 1.5, 1.6, 1.2 * s, 0.15, -0.2, ROT:Lerp(DUNKEL, 0.35), METALL)
			t.z(1, 0.5, 1.6 * s, 0, -0.3, DUNKEL, "x", METALL) -- Trommeln mit Munition
		end
		t.q(0.9, 0.2, 0.1, 0, 0.55, 0.9, GLUT, NEON)
	end,
	flak = function(t)
		sockel(t, 3.4)
		t.z(1.2, 1, 0, -1.1, 0, STAHL, "y", METALL)
		local o = CFrame.new(-0.2, 0.3, 0) * grad(-38, 0, 0)
		for _, x in { -0.58, 0.58 } do
			for _, y in { -0.45, 0.45 } do
				local p = (o * CFrame.new(x, y, 0)).Position
				t.z(0.92, 2.7, p.X, p.Y, p.Z, DUNKEL, "z", METALL, grad(-38, 0, 0))
				local q = (o * CFrame.new(x, y, 1.35)).Position
				t.k(0.7, q.X, q.Y, q.Z, ROT, METALL)
				local v = (o * CFrame.new(x, y, 1.62)).Position
				t.k(0.28, v.X, v.Y, v.Z, HELL, METALL)
			end
		end
		t.q(2.5, 0.28, 0.6, o.Position.X, o.Position.Y, o.Position.Z, STAHL, METALL, grad(-38, 0, 0))
		t.stab(Vector3.new(1.5, -1.5, -0.6), Vector3.new(1.6, 1.1, -0.6), 0.18, STAHL, METALL) -- Radarschirm
		t.z(1.3, 0.16, 1.6, 1.5, -0.45, HELL, "z", METALL, grad(-20, 24, 0))
		t.k(0.26, 1.7, 1.55, 0, GRUEN, NEON)
	end,
	shd = function(t)
		sockel(t, 3.2)
		local BLAU = rgb(90, 196, 255)
		for i = 0, 3 do
			local w = i * math.pi / 2 + math.pi / 4
			local a = Vector3.new(math.cos(w) * 1.35, -1.6, math.sin(w) * 1.35)
			t.stab(a, a * Vector3.new(1.15, 0, 1.15) + Vector3.new(0, 0.1, 0), 0.34, DUNKEL, METALL)
			t.stab(a * Vector3.new(1.15, 0, 1.15) + Vector3.new(0, 0.1, 0), Vector3.new(math.cos(w) * 0.55, 1.7, math.sin(w) * 0.55), 0.24, STAHL, METALL)
		end
		t.z(0.8, 1.4, 0, -1.1, 0, STAHL, "y", METALL)
		t.reif(CFrame.new(0, -0.9, 0) * grad(90), 0.85, 0.16, ROT, 0, 12)
		t.k(1.5, 0, 0.3, 0, rgb(210, 242, 255), NEON)
		t.k(2.1, 0, 0.3, 0, BLAU, NEON, 0.62)
		t.reif(CFrame.new(0, 0.3, 0) * grad(72, 0, 12), 1.5, 0.12, BLAU, 0.1, 18)
		t.reif(CFrame.new(0, 0.3, 0) * grad(105, 0, -20), 1.75, 0.08, BLAU, 0.3, 18)
	end,
	mine = function(t)
		sockel(t, 3.6)
		for _, s in { -1, 1 } do
			t.q(0.5, 3.5, 0.9, 1.5 * s, -0.1, 0, ROT:Lerp(DUNKEL, 0.3), METALL)
			for i = 0, 3 do t.q(0.54, 0.3, 0.94, 1.5 * s, -1.2 + i * 0.9, 0, if i % 2 == 0 then GOLD else DUNKEL, nil, grad(0, 0, 0)) end
		end
		t.q(3.7, 0.7, 1.3, 0, 1.75, 0, DUNKEL, METALL)
		t.z(0.6, 1.1, 0, 1, 0, HELL, "y", METALL)
		t.q(2.3, 0.5, 1.7, 0, 0.45, 0, STAHL, METALL)
		-- der Schrottwürfel, halb gepresst: verbogene Bleche und eine Mutter
		t.q(1.7, 1, 1.4, 0, -1, 0, rgb(132, 104, 82), METALL, grad(0, 14, 0))
		t.q(1.3, 0.5, 0.3, -0.3, -0.7, 0.75, GOLD, METALL, grad(12, 10, 16))
		t.q(0.9, 0.4, 0.3, 0.5, -1.15, 0.8, rgb(90, 130, 170), METALL, grad(-8, 20, -22))
		t.z(0.6, 0.24, 0.35, -0.55, 0.85, HELL, "z", METALL)
		t.k(0.3, 1.5, 1.8, 0.7, GLUT, NEON)
	end,
	rep = function(t)
		sockel(t, 3.4)
		t.q(2, 2.6, 2, -0.3, -0.3, -0.3, DUNKEL, METALL)
		t.q(2.2, 0.3, 2.2, -0.3, 1, -0.3, STAHL, METALL)
		t.q(1.1, 1.5, 0.12, -0.3, -0.4, 0.72, rgb(120, 236, 130), NEON)
		for _, s in { -1, 1 } do t.q(0.2, 1.8, 0.24, -0.3 + 0.65 * s, -0.4, 0.75, STAHL, METALL) end
		t.stab(Vector3.new(1.4, -1.6, 0.5), Vector3.new(1.75, 0.7, 0.5), 0.4, ROT, METALL) -- Schweißarm
		t.stab(Vector3.new(1.75, 0.7, 0.5), Vector3.new(0.75, 1.5, 1.2), 0.32, ROT, METALL)
		t.stab(Vector3.new(0.75, 1.5, 1.2), Vector3.new(0.2, 0.55, 1.2), 0.2, HELL, METALL)
		t.k(0.55, 1.75, 0.7, 0.5, STAHL, METALL)
		t.k(0.5, 0.15, 0.4, 1.2, rgb(255, 244, 200), NEON)
		for i = 0, 6 do
			local w = i / 7 * 6.283 + 0.3
			t.stab(Vector3.new(0.15, 0.4, 1.25), Vector3.new(0.15 + math.cos(w) * (0.7 + 0.35 * (i % 2)), 0.4 + math.sin(w) * (0.7 + 0.35 * (i % 2)), 1.4), 0.07, rgb(255, 190, 70), NEON)
		end
	end,
	lenk = function(t) -- Suchkopf: Linse im Fadenkreuz-Gestell, dahinter das Leitwerk
		t.z(1.9, 2.4, 0, 0, -0.6, HELL, "z", METALL)
		t.z(2.05, 0.4, 0, 0, -0.1, ROT, "z", METALL)
		t.z(2.05, 0.3, 0, 0, 0.55, DUNKEL, "z", METALL)
		t.k(1.5, 0, 0, 0.75, rgb(40, 14, 18), Enum.Material.Glass)
		t.k(0.7, 0, 0, 1.25, rgb(255, 60, 50), NEON)
		for i = 0, 3 do
			local r = grad(0, 0, i * 90 + 45)
			local p = r * Vector3.new(0, 1.6, 0)
			t.q(0.16, 1.5, 1.5, p.X, p.Y, -1.2, ROT, METALL, r)
			local q = r * Vector3.new(0, 1.15, 0)
			t.stab(Vector3.new(q.X, q.Y, 0.6), Vector3.new(q.X * 1.25, q.Y * 1.25, 1.9), 0.16, STAHL, METALL)
		end
		t.reif(CFrame.new(0, 0, 1.9), 1.45, 0.13, GLUT, 0, 18)
	end,
	panzer = function(t) -- Rumpf mit aufgenieteten Platten, ein Geschoss steckt verbogen darin
		t.z(2, 3.8, 0, 0, 0, DUNKEL, "y", METALL)
		for i = 0, 5 do
			local w = i / 6 * 6.283 + 0.26
			local r = CFrame.Angles(0, -w + math.pi / 2, 0)
			for _, y in { -1.2, 0.35 } do
				t.q(1, 1.35, 0.3, math.cos(w) * 1.12, y + (i % 2) * 0.28, math.sin(w) * 1.12, if (i + (if y > 0 then 1 else 0)) % 3 == 0 then ROT else STAHL, METALL, r)
				for _, e in { -0.36, 0.36 } do
					local p = r * Vector3.new(e, 0.5, 0.2)
					t.k(0.18, math.cos(w) * 1.12 + p.X, y + (i % 2) * 0.28 + 0.5, math.sin(w) * 1.12 + p.Z, HELL, METALL)
				end
			end
		end
		t.z(1.5, 0.5, 0, 2, 0, HELL, "y", METALL)
		t.k(0.9, 0.5, 0.2, 1.35, rgb(28, 26, 30), METALL)
		t.stab(Vector3.new(0.45, 0.2, 1.3), Vector3.new(1.1, 0.75, 2.3), 0.42, GOLD, METALL, nil, true)
		for i = 0, 4 do t.stab(Vector3.new(0.45, 0.2, 1.4), Vector3.new(0.45 + math.cos(i * 1.3) * 0.9, 0.2 + math.sin(i * 1.3) * 0.9, 1.9), 0.07, rgb(255, 180, 70), NEON) end
	end,
	kopf = function(t) -- großer Sprengkopf mit Warnband und Blechschädel
		t.z(2.7, 1.7, 0, -1, 0, ROT, "y", METALL)
		t.k(2.7, 0, 0, 0, ROT, METALL)
		t.z(1.7, 1.2, 0, 1, 0, ROT:Lerp(DUNKEL, 0.2), "y", METALL)
		t.k(1.7, 0, 1.6, 0, HELL, METALL)
		t.z(0.4, 0.9, 0, 2.3, 0, GOLD, "y", METALL)
		for i = 0, 11 do
			local w = i / 12 * 6.283
			t.q(0.74, 0.5, 0.12, math.cos(w) * 1.36, -1.5, math.sin(w) * 1.36, if i % 2 == 0 then GOLD else DUNKEL, nil, CFrame.Angles(0, -w + math.pi / 2, 0))
		end
		t.z(3, 0.35, 0, -2, 0, DUNKEL, "y", METALL)
		t.schaedel(0, -0.2, 1.25, 0.62, HELL, GLUT)
	end,
	-- Seit den Zusätzen (RkZusatz.luau)
	stoer = function(t) -- Störsender: Spulenturm im Stahlgerüst, oben zwei Schüsseln und Dornen
		sockel(t, 3)
		t.z(0.9, 3, 0, -0.1, 0, DUNKEL, "y", METALL)
		for i = 0, 2 do
			t.z(1.7, 0.42, 0, -1.1 + i * 0.85, 0, rgb(198, 120, 64), "y", METALL)
			t.z(1.78, 0.14, 0, -0.75 + i * 0.85, 0, GLUT, "y", NEON)
		end
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				t.stab(Vector3.new(x * 1.1, -1.7, z * 1.1), Vector3.new(x * 0.95, 1.4, z * 0.95), 0.26, STAHL, METALL)
				t.zacke(0.34, 0.8, 0.26, x * 0.95, 1.4, z * 0.95, HELL, METALL, grad(0, 0, -x * 16))
			end
		end
		t.q(3.6, 0.22, 0.3, 0, 1.75, 0, DUNKEL, METALL)
		t.k(0.7, 0, 2.1, 0, ROT, NEON)
		for _, s in { -1, 1 } do
			t.z(1.3, 0.2, s * 1.6, 1.85, 0.3, HELL, "z", METALL, grad(-14, s * 16, 0))
			t.z(0.7, 0.24, s * 1.6, 1.85, 0.36, DUNKEL, "z", METALL, grad(-14, s * 16, 0))
			t.stab(Vector3.new(s * 1.6, 1.85, 0.4), Vector3.new(s * 1.75, 1.95, 1.1), 0.1, ROT, METALL)
		end
	end,
	netz = function(t) -- Fangnetz: eine Rakete hängt mit der Nase voran in Stahlseilen
		for _, s in { -1, 1 } do
			t.stab(Vector3.new(s * 2, -2, 0), Vector3.new(s * 2, 1.9, 0), 0.34, DUNKEL, METALL)
			t.zacke(0.44, 0.7, 0.3, s * 2, 1.9, 0, ROT, METALL)
		end
		for i = 0, 4 do
			local y = 1.7 - i * 0.62
			local tief = 0.5 + i * 0.28
			t.stab(Vector3.new(-2, y, 0), Vector3.new(0, y - tief, 0.4), 0.09, HELL, METALL)
			t.stab(Vector3.new(2, y, 0), Vector3.new(0, y - tief, 0.4), 0.09, HELL, METALL)
		end
		for i = -2, 2 do t.stab(Vector3.new(i * 0.72, 1.55 - (2 - math.abs(i)) * 0.42, 0.2), Vector3.new(i * 0.42, -1.7, 0.5), 0.09, HELL, METALL) end
		local r = grad(0, 0, 14)
		t.z(0.95, 2, 0.25, 0.5, 0.75, STAHL, "y", METALL, r)
		t.k(0.95, 0.5, -0.52, 0.75, ROT, METALL)
		t.z(1, 0.24, 0.3, 0.2, 0.75, GOLD, "y", METALL, r)
		for _, s in { -1, 1 } do t.w(0.16, 0.9, 0.8, 0.02 + s * 0.6, 1.25, 0.75, ROT, METALL, grad(0, 90 * s, 0)) end
		t.zacke(0.6, 1.1, 0.3, -0.05, 1.55, 0.75, GLUT, NEON, r)
	end,
	duese = function(t) -- Sprungdüse: zwei Triebwerke auf dem Rücken, Flammen nach unten
		t.q(2.2, 1.9, 0.9, 0, 0.5, -0.3, DUNKEL, METALL)
		t.schaedel(0, 0.75, 0.35, 0.5, HELL, GLUT)
		for _, s in { -1, 1 } do
			t.z(1.15, 2.5, s * 1.5, 0.5, 0, STAHL, "y", METALL)
			t.k(1.15, s * 1.5, 1.75, 0, ROT, METALL)
			t.z(1.22, 0.24, s * 1.5, 0.9, 0, GOLD, "y", METALL)
			t.z(0.9, 0.5, s * 1.5, -0.9, 0, DUNKEL, "y", METALL)
			t.w(0.16, 1.1, 1, s * 2.25, 0.2, 0, ROT, METALL, grad(0, 90 * s, 0))
			t.zacke(0.95, 1.5, 0.5, s * 1.5, -1.05, 0, GLUT, NEON, grad(0, 0, 180))
			t.zacke(0.5, 0.95, 0.56, s * 1.5, -1.05, 0.05, rgb(255, 226, 130), NEON, grad(0, 0, 180))
		end
	end,
	feld = function(t) -- Reparaturfeld: Kasten mit vier Schweißarmen, darum ein Lichtkreis
		t.reif(CFrame.new(0, -1.5, 0) * grad(90), 2.1, 0.16, rgb(120, 236, 130), 0, 18)
		t.z(3.6, 0.16, 0, -1.7, 0, DUNKEL, "y", METALL)
		t.q(1.5, 1.1, 1.5, 0, -1, 0, STAHL, METALL)
		t.q(1.6, 0.2, 1.6, 0, -0.4, 0, ROT, METALL)
		t.q(1, 0.5, 0.1, 0, -1, 0.78, rgb(120, 236, 130), NEON)
		for i = 0, 3 do
			local w = i * math.pi / 2 + 0.6
			local a = Vector3.new(math.cos(w) * 0.5, -0.3, math.sin(w) * 0.5)
			local b = Vector3.new(math.cos(w) * 1.35, 1.1, math.sin(w) * 1.35)
			local c = Vector3.new(math.cos(w) * 1.75, -0.1, math.sin(w) * 1.75)
			t.stab(a, b, 0.28, HELL, METALL)
			t.stab(b, c, 0.2, ROT, METALL)
			t.k(0.4, b.X, b.Y, b.Z, DUNKEL, METALL)
			t.k(0.34, c.X, c.Y, c.Z, rgb(255, 244, 200), NEON)
		end
	end,
	blick = function(t) -- Aufklärer: Drohne mit einem großen Auge und vier Rotoren
		t.k(2, 0, 0, 0, STAHL, METALL)
		t.z(1.3, 0.5, 0, 0, 0.85, DUNKEL, "z", METALL)
		t.k(1, 0, 0, 0.95, rgb(255, 60, 50), NEON)
		t.k(0.4, 0, 0, 1.4, DUNKEL, METALL)
		for _, x in { -1, 1 } do
			for _, z in { -1, 1 } do
				t.stab(Vector3.new(x * 0.6, 0.3, z * 0.6), Vector3.new(x * 1.7, 0.85, z * 1.2), 0.22, DUNKEL, METALL)
				t.z(1.5, 0.08, x * 1.7, 1.05, z * 1.2, HELL, "y", METALL)
				t.z(0.34, 0.4, x * 1.7, 0.95, z * 1.2, ROT, "y", METALL)
			end
		end
		t.q(0.5, 0.24, 0.1, 0, 0.72, 0.8, HELL, METALL, grad(0, 0, 0))
		for _, s in { -1, 1 } do t.zacke(0.4, 1.1, 0.2, s * 0.6, -0.8, 0.2, ROT, METALL, grad(0, 0, 180 + s * 14)) end
	end,
}
B.MODELL = MODELL
B.bild = function(...: any): any return (B :: any).bauBild(...) end -- für andere Fenster und zum Zeichnen
-- Kamera so stellen, dass das ganze Modell gerade hineinpasst
local function einpassen(kam: Camera, m: Instance, schmal: number) -- schmal: Höhe durch Breite des Bildes
	local a, b = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, t in m:GetDescendants() do
		if t:IsA("BasePart") and t.Transparency < 0.95 then
			local c, g = t.CFrame, t.Size / 2
			local r, o, v = c.RightVector * g.X, c.UpVector * g.Y, c.LookVector * g.Z
			local h = Vector3.new(math.abs(r.X) + math.abs(o.X) + math.abs(v.X), math.abs(r.Y) + math.abs(o.Y) + math.abs(v.Y), math.abs(r.Z) + math.abs(o.Z) + math.abs(v.Z))
			local u, w = c.Position - h, c.Position + h
			a = Vector3.new(math.min(a.X, u.X), math.min(a.Y, u.Y), math.min(a.Z, u.Z))
			b = Vector3.new(math.max(b.X, w.X), math.max(b.Y, w.Y), math.max(b.Z, w.Z))
		end
	end
	local gr, mitte = b - a, (a + b) / 2
	kam.FieldOfView = 24
	-- Langes (Sandsäcke, Draht) mehr von der Seite, damit es ins Bild passt; Flaches (Minen, Draht) mehr von oben
	local seitlich = if gr.X > gr.Z * 2 then -1.5 else -0.52
	local r = Vector3.new(seitlich, 0, -1).Unit
	local hoch = if gr.Y < 1 then 1 elseif gr.Y < 3.5 and gr.X > 6 then 0.6 else 0.38
	local breit = gr.X * math.abs(r.Z) + gr.Z * math.abs(r.X)
	local tief = gr.X * math.abs(r.X) + gr.Z * math.abs(r.Z)
	local h = hoch / math.sqrt(1 + hoch * hoch) -- so viel von der Tiefe sieht man als Höhe
	local weit = math.max(gr.Y * math.sqrt(1 - h * h) + tief * h, breit * schmal) / 2 / math.tan(math.rad(12)) * 1.03 + tief * 0.36
	kam.CFrame = CFrame.lookAt(mitte + (r + Vector3.new(0, hoch, 0)).Unit * weit, mitte)
end
local function bauBild(kasten: any, id: string, nr: number?, stufe: number?, team: number?): any
	local vp, kam = Buehne.viewport(nil, kasten.ZIndex + 1)
	vp.Name = "Bild3D"
	local q = Wa.VON[id]
	local kg = kasten.Size
	local schmal = if kg.X.Offset > 0 and kg.X.Scale == 0 then math.max(1, kg.Y.Offset / kg.X.Offset) else 1
	local mitte, weit, winkel, hoch = Vector3.zero, 11.4, 0.5, 3.2
	if q and not nr then
		local m = Kaufbau.bild(id, stufe or 1, team or 0)
		m.Parent = vp
		einpassen(kam, m, schmal)
	elseif nr then
		local b = Raketenbild.zeichnen(vp, nr, stufe)
		mitte, weit, winkel, hoch = b.mitte, b.weit * schmal, b.winkel, b.hoch * schmal
		kam.CFrame = CFrame.lookAt(mitte + Vector3.new(math.sin(winkel + math.pi) * weit, hoch, math.cos(winkel + math.pi) * weit), mitte)
	else
		local m = Instance.new("Model")
		MODELL[id](PerkBild.werkzeug(m))
		m.Parent = vp
		weit, hoch = weit * schmal, hoch * schmal
		kam.CFrame = CFrame.lookAt(Vector3.new(math.sin(winkel) * weit, hoch, math.cos(winkel) * weit), Vector3.new(0, 0, 0))
	end
	vp.Parent = kasten
	return vp
end

(B :: any).bauBild = bauBild

-- ---------- Was es gibt ----------
-- was = Kauf-Nummer · aus = Ausbau-Nummer · ware = Platz in RkWaren.LISTE · bau = Nummer des Bauwerks (Anzahl, Stufe) · hp = Leben je Stufe
type Zeile = { was: number, aus: number?, id: string, nr: number?, name: string, text: string, werte: string?, preis: number, bau: number?, ware: number?, hp: { number }?, danach: string?, verb: number?, zusatz: boolean?, kom: number? }
local AUSBAU = { "Mehr Leben, schießt schneller", "Mehr Leben, trifft öfter", "Stärkerer Schild, lädt schneller", "Mehr Leben, mehr Schrott" }
local ABTEILE: { { name: string, zeichen: string, farbe: Color3, zeilen: { Zeile } } } = {
	{ name = "Raketen", zeichen = "basis", farbe = rgb(255, 92, 62), zeilen = {} },
	{ name = "Verteidigung", zeichen = "wehr", farbe = rgb(244, 176, 52), zeilen = {} },
	{ name = "Luftabwehr", zeichen = "radar", farbe = rgb(84, 172, 255), zeilen = {} },
	{ name = "Versorgung", zeichen = "versorgung", farbe = rgb(66, 206, 128), zeilen = {} },
	{ name = "Verbesserungen", zeichen = "ausbau", farbe = rgb(176, 124, 255), zeilen = {} },
	{ name = "Empfohlen", zeichen = "liste", farbe = rgb(236, 242, 255), zeilen = {} }, -- Nummer 6, gefüllt von raten()
}
local WOHIN = { 2, 3, 3, 4, 4 } -- in welchem Abteil stehen Geschützturm, Raketenabwehr, Schildgenerator, Schrottpresse und Reparatur
do
	for i, Rk in RD.RAKETEN do
		if not Rk.rb and not Rk.ware then table.insert(ABTEILE[1].zeilen, { was = 4 + i, id = Rk.id, nr = i, name = Rk.n, text = Rk.d, preis = Rk.p, zusatz = X.NEU[Rk.id] ~= nil,
			werte = if Rk.nebel then "Rauch " .. Rk.nebel .. " s, Flugzeit " .. Rk.T .. " s" else "Schaden " .. zahl(Rk.dmg) .. (if Rk.k then " × " .. Rk.k else "") .. ", Flugzeit " .. Rk.T .. " s" }) end
	end
	table.sort(ABTEILE[1].zeilen, function(a: Zeile, b: Zeile): boolean
		return if a.preis ~= b.preis then a.preis < b.preis else a.was < b.was
	end)
	for i, W in RD.BAUWERKE do
		if W.ware then continue end
		local neu_ = i == X.STOER
		table.insert(ABTEILE[WOHIN[i] or 3].zeilen, { was = if neu_ then X.KAUF.stoer else i - 1, aus = if i <= 4 then 19 + i else nil, id = W.id, name = W.n, text = W.d, preis = W.p, bau = if i <= 4 then i else nil, zusatz = neu_, hp = if i <= 4 then RD.STUFEN[i].hp else nil, danach = AUSBAU[i] })
	end
	-- Die neuen Waren (shared/RkWaren.luau) stehen hinter den alten, Raketen nach dem Preis dazwischen
	for i, q in Wa.LISTE do
		table.insert(ABTEILE[q.gruppe].zeilen, { was = Wa.KAUF + i, aus = Wa.AUSBAU + i, id = q.id, nr = q.rk, name = q.n, text = q.d, preis = q.p[1], ware = i, bau = q.bau, zusatz = true })
	end
	table.sort(ABTEILE[1].zeilen, function(a: Zeile, b: Zeile): boolean
		return if a.preis ~= b.preis then a.preis < b.preis else a.was < b.was
	end)
	table.insert(ABTEILE[3].zeilen, { was = X.KAUF.netz, id = "netz", name = "Fangnetz", text = "Fängt die nächste Rakete am Kern. Nicht Titan, nicht Bohrer", preis = X.NETZ.p, zusatz = true })
	for i, V in R.RK_VERB do table.insert(ABTEILE[5].zeilen, { was = 23 + i, id = V.id, name = V.n, text = V.d, preis = V.p, verb = i }) end

	-- Kommando (Taste F): kostet nichts, eines ist gewählt. was: nur eine Nummer für die Anzeige, gekauft wird hier nichts
	for i = 1, 3 do table.insert(ABTEILE[5].zeilen, { was = 60 + i, id = X.KOM[i].id, name = X.KOM[i].n, text = X.KOM[i].d, preis = 0, kom = i, zusatz = true }) end
end
B.ABTEILE = ABTEILE
local ABTEIL_VON: { [Zeile]: number } = {} -- zu welchem Abteil gehört eine Ware (auch wenn sie gerade bei „Empfohlen“ steht)
for a = 1, 5 do for _, z in ABTEILE[a].zeilen do ABTEIL_VON[z] = a end end
-- Ohne „Extras“ (private Runde) gibt es die neuen Zeilen nicht. Alle gegen alle: Was eigene Plätze braucht, passt nicht in eine kleine Stellung
local ALLE: { { Zeile } } = {}
for a = 1, 5 do ALLE[a] = ABTEILE[a].zeilen end
local mitZusatz, fuerAlle = true, false
local function zusatzZeilen(an: boolean, alle: boolean): boolean
	if an == mitZusatz and alle == fuerAlle then return false end
	mitZusatz, fuerAlle = an, alle
	for a, l in ALLE do
		local neue: { Zeile } = {}
		for _, z in l do
			if alle and ((z.ware and z.bau) or z.id == "stoer") then continue end
			if an or not z.zusatz then table.insert(neue, z) end
		end
		ABTEILE[a].zeilen = neue
	end
	return true
end
local GRUND: { [string]: string } = { voll = "Mehr geht nicht", platz = "Kein Bauplatz frei", warte = "Noch nicht wieder bereit", keins = "Erst bauen, dann ausbauen", aus = "–", kern = "Erst wenn dein Kern wieder steht", ziel = "Gerade steht kein fremder Kern", ueber = "Nicht in der Überstunde", gewaehlt = "Gewählt – einsetzen mit der Taste F", nah = "Wechseln nur an deiner Basis" }
local KURZ: { [string]: string } = { voll = "Steht schon", platz = "Kein Platz", keins = "Erst kaufen", ueber = "Überstunde", gewaehlt = "Gewählt", nah = "Zur Basis", aus = "–", kern = "Kern fehlt", ziel = "Kein Ziel" } -- dasselbe in zwei Worten, für die Knöpfe

-- ---------- Aufbau ----------
local leiste: any, feld: any, fang: any = nil, nil, nil
local L: any = {} -- Teile der Leiste und der Kopfzeile
local D: any = {} -- das große Feld rechts: die ausgewählte Ware
local seiten: { any } = {} -- je Abteil: Rollbereich und Kacheln
local stand: any = nil
-- b, h: Platz für Liste und Feld; links: Breite der Liste
local masse: { klein: boolean, touch: boolean, team: number?, b: number, h: number, links: number, oben: number } = { klein = false, touch = false, b = 0, h = 0, links = 0, oben = 0 }
-- Stand einer Ware aus RkWaren: { Anzahl, Stufe, Kaufgrund, Ausbaugrund, Wartezeit }
local function warenstand(z: Zeile): any
	local k = stand and stand.mehr and stand.mehr.kauf
	return if z.ware and k then k.waren[z.ware] else nil
end
-- Anzahl und Stufe von dem, was schon da ist
local function wieviel(z: Zeile): (number, number)
	local w = warenstand(z)
	if w then return w[1], w[2] end
	local b = if z.bau and not z.ware then stand.rk.seiten[stand.rk.team + 1].bau[z.bau] else nil
	if b then return b.n, b.lv end
	return 0, 1
end
-- Ausbauen: „“ = ja, sonst der Grund; dazu der Preis
local function ausbau(z: Zeile): (string, number)
	local w = warenstand(z)
	local _, lv = wieviel(z)
	if w and z.ware then return w[4], Wa.LISTE[z.ware].p[math.clamp(lv + 1, 2, 3)] end
	if z.ware or not z.bau then return "aus", 0 end
	return stand.rk.warum[tostring(z.aus)] or "aus", RD.STUFEN[z.bau].p[math.min(lv, 2)]
end
-- Kann man das gerade kaufen? „“ = ja, sonst der Grund. Das Kommando wechselt man umsonst, aber nur an der eigenen Basis oder zerstört
local function grundVon(z: Zeile): string
	if z.kom then
		local kom = stand.mehr and stand.mehr.kom
		return if not kom then "aus" elseif kom.nr == z.kom then "gewaehlt" elseif kom.wahl then "" else "nah"
	end
	local w = warenstand(z)
	if w then return w[3] end
	return stand.rk.warum[tostring(z.was)] or "aus"
end
-- Preis jetzt: Funkturm und Kiste machen Raketen billiger
local function preisVon(z: Zeile): number
	local p = stand.mehr and stand.mehr.preise
	return (p and p[tostring(z.was)]) or z.preis
end
-- Alles, was Kachel, Feld und „Empfohlen“ über eine Ware wissen müssen, an einer Stelle gerechnet
local function lageVon(z: Zeile): any
	local rk = stand.rk
	local my = rk.seiten[rk.team + 1]
	local w, q = warenstand(z), if z.ware then Wa.LISTE[z.ware] else nil
	local n, lv = wieviel(z)
	local hof, rakete = q ~= nil and q.art == "hof", q ~= nil and q.art == "rakete"
	local l: any = { n = n, q = q, hof = hof, grund = grundVon(z), preis = preisVon(z), stufe = if hof and n == 0 then 0 else lv, aus = "aus", ausPreis = 0 }
	l.max = if q then q.max elseif z.bau then RD.BAUWERKE[z.bau :: number].max else 1
	l.da = n > 0 or rakete -- es gibt etwas, das man ausbauen kann
	if z.aus then l.aus, l.ausPreis = ausbau(z) end
	l.geht, l.ausGeht = l.grund == "", l.aus == ""
	l.warte = if w then w[5] elseif z.id == "rep" then my.rep or 0 elseif z.id == "netz" and stand.mehr and stand.mehr.netz then stand.mehr.netz.warte else 0
	if l.grund == "geld" or l.grund == "voll" or l.geht then l.warte = 0 end
	l.hat = z.verb ~= nil and my.rkv ~= nil and my.rkv[z.verb] == true
	l.gewaehlt = l.grund == "gewaehlt"
	l.voll = l.grund == "voll" and (z.bau ~= nil or hof)
	l.fertig = l.hat or (l.grund == "voll" and z.id == "stoer") or (l.voll and l.stufe >= 3)
	l.emp = if (my.emp or 0) > 0 and z.bau and n > 0 and (ABTEIL_VON[z] == 3 or z.bau == 1) then my.emp else 0
	-- 1 = geht gerade, 2 = geht gerade nicht, 3 = fertig ausgebaut, 4 = Kommando (eigene Überschrift)
	l.rang = if z.kom then 4 elseif l.fertig then 3 elseif l.geht or l.ausGeht then 1 else 2
	return l
end
local function setze(o: any, was: string, wert: any)
	if o[was] ~= wert then o[was] = wert end
end
local function schrift(eltern: Instance, name: string, t: string, pos: UDim2, gr: UDim2, hoch: number, farbe: Color3?, links: boolean?, z: number?): any
	local l = Werk.text(eltern, t, pos, gr, hoch, farbe, z or 5, links)
	l.Name = name
	return l
end
local function legen(o: any, x: number, y: number, b: number, h: number, hoch: number?) -- Ort, Maß und größte Schrift
	o.Position, o.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(b, h)
	if hoch then
		local g = o:FindFirstChildOfClass("UITextSizeConstraint")
		if g then g.MaxTextSize = hoch end
	end
end
local function schrottZahl(eltern: Instance, pos: UDim2, gr: UDim2, hoch: number, z: number): (any, any) -- Mutter und Zahl nebeneinander
	local k = neu("Frame", { Name = "Schrott", BackgroundTransparency = 1, Position = pos, Size = gr, ZIndex = z }, eltern)
	local s = neu("Frame", { Name = "Mutter", BackgroundTransparency = 1, Size = UDim2.new(0, hoch, 1, 0), ZIndex = z }, k)
	Glas.symbol(s, "schrott", hoch - 1, GOLD, z)
	local l = schrift(k, "Zahl", "", UDim2.fromOffset(hoch + 3, 0), UDim2.new(1, -hoch - 3, 1, 0), hoch, GOLD, true, z) -- (nicht „Fest“: Der Übersetzer schreibt 2.800 je Sprache richtig, englisch 2,800)
	return l, k
end

-- ---------- Großer Knopf: oben der Preis, darunter was er tut – oder warum es gerade nicht geht ----------
local function knopfBauen(f: any, name: string, farbe: Color3, hoch: number): any
	local k: any = { farbe = farbe, hoch = hoch }
	k.b = neu("TextButton", { Name = name, Text = "", AutoButtonColor = true, BackgroundColor3 = farbe, BorderSizePixel = 0, ZIndex = 7, Selectable = false }, f)
	rund(k.b, 11)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(WEISS, rgb(176, 186, 200)) }, k.b)
	k.rand = Werk.strich(k.b, WEISS, 1, 0.7)
	k.preis, k.preisK = schrottZahl(k.b, UDim2.fromOffset(0, 4), UDim2.fromOffset(60, hoch + 2), hoch, 8)
	k.tun = schrift(k.b, "Tun", "", UDim2.fromOffset(4, hoch + 6), UDim2.new(1, -8, 1, -hoch - 9), 12, WEISS, nil, 8)
	-- Controller: welche Taste
	k.taste = schrift(k.b, "Padtaste", if name == "Ausbauen" then "X" else "A", UDim2.fromOffset(4, 4), UDim2.fromOffset(16, 16), 11, WEISS, nil, 9)
	k.taste.BackgroundTransparency, k.taste.BackgroundColor3, k.taste.Visible = 0.2, Werk.BG, false
	k.taste:SetAttribute("Fest", true)
	Werk.kreis(k.taste)
	return k
end
local function knopfOrt(k: any, x: number, y: number, b: number, h: number)
	k.breit = b
	k.b.Position, k.b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(b, h)
	k.tunOben = k.hoch + (if h >= 52 then 9 elseif h >= 46 then 6 else 4)
	k.rund = if h >= 52 then 7 elseif h >= 46 then 4 else 3
end
local KLAR = rgb(150, 190, 255) -- gerade nicht möglich: klares Glas mit einem Hauch Blau statt Grau
-- p: Preis oder nil (kostet nichts oder es geht um etwas anderes) · geht: farbig und hell
local function knopfNeu(k: any, p: number?, geht: boolean, tun: string, rot: boolean, billig: boolean)
	setze(k.b, "BackgroundColor3", if geht then k.farbe else KLAR)
	setze(k.b, "BackgroundTransparency", if geht then 0.04 else 0.84)
	setze(k.rand, "Transparency", if geht then 0.5 else 0.78)
	setze(k.preisK, "Visible", p ~= nil)
	if p then
		local t = zahl(p)
		setze(k.preis, "Text", t)
		setze(k.preis, "TextColor3", if geht then WEISS elseif rot then rgb(255, 168, 148) else GRAU)
		local b = k.hoch + 4 + #string.gsub(t, "%.", "") * k.hoch * 0.7 + (if #t > 3 then k.hoch * 0.3 else 0) + 2 -- Mutter und Zahl zusammen in die Mitte
		setze(k.preisK, "Position", UDim2.fromOffset(math.max(4, math.floor((k.breit - b) / 2)), k.rund))
		setze(k.preisK, "Size", UDim2.fromOffset(math.min(k.breit - 6, math.ceil(b)), k.hoch + 2))
	end
	setze(k.tun, "Text", tun)
	setze(k.tun, "TextColor3", if geht and billig then rgb(220, 255, 160) elseif geht then WEISS elseif rot then rgb(255, 196, 178) else HELL)
	setze(k.tun, "Position", if p then UDim2.fromOffset(4, k.tunOben) else UDim2.fromOffset(6, 3))
	setze(k.tun, "Size", if p then UDim2.new(1, -8, 1, -k.tunOben - 3) else UDim2.new(1, -12, 1, -6))
end

-- ---------- Empfohlen: höchstens vier Käufe, die jetzt sinnvoll sind ----------
type Rat = { z: Zeile, aus: boolean, art: string, text: string }
local RAT: { Rat } = {}
local function zeileVon(id: string): Zeile?
	for a = 1, 5 do
		for _, z in ABTEILE[a].zeilen do if z.id == id then return z end end
	end
	return nil
end
local function kernAnteil(): number
	local my = stand.rk.seiten[stand.rk.team + 1]
	return if my.mhp and my.mhp > 0 then my.hp / my.mhp else 1
end
local function steht(...: string): boolean
	for _, id in { ... } do
		local z = zeileVon(id)
		if z and (wieviel(z)) > 0 then return true end
	end
	return false
end
-- Stimmt der Rat noch? (gekauft, repariert, kein Platz mehr: nein)
local function ratGilt(r: Rat): boolean
	local g = if r.aus then ausbau(r.z) else grundVon(r.z)
	if g ~= "" and g ~= "geld" then return false end
	if r.art == "rep" then return kernAnteil() < 0.85 end
	if r.art == "luft" then return not steht("flak", "abfang", "schnellflak") end
	if r.art == "turm" then return not steht("tur", "mg") end
	if r.art == "bau" then return (wieviel(r.z)) == 0 end
	return true
end
local function raeteSammeln(): { Rat }
	local l: { Rat }, schrott = {}, stand.rk.schrott
	local function dazu(z: Zeile?, art: string, text: string?, aus: boolean?)
		if not z then return end
		local r: Rat = { z = z, aus = aus == true, art = art, text = text or z.text }
		if ratGilt(r) then table.insert(l, r) end
	end
	local function erste(ids: { string }): Zeile? -- das Erste, das man bezahlen kann, sonst das Erste, das es gibt
		local sonst: Zeile? = nil
		for _, id in ids do
			local z = zeileVon(id)
			if not z then continue end
			local g = grundVon(z)
			if g == "" then return z end
			if g == "geld" and not sonst then sonst = z end
		end
		return sonst
	end
	if kernAnteil() < 0.7 then dazu(zeileVon("rep"), "rep", "Dein Kern ist beschädigt") end
	dazu(erste({ "flak", "schnellflak", "abfang" }), "luft", "Noch keine Luftabwehr")
	dazu(erste({ "tur", "mg" }), "turm", "Noch kein Turm in deiner Basis")
	dazu(zeileVon("mine"), "bau")
	-- die stärkste Rakete, die man bezahlen kann; sonst die billigste
	local rakete: Zeile? = nil
	for _, z in ABTEILE[1].zeilen do
		local Rk = RD.RAKETEN[z.nr :: number]
		if (Rk.dmg or 0) <= 0 or Rk.nebel then continue end
		if grundVon(z) == "" and preisVon(z) <= schrott or not rakete then rakete = z end
	end
	dazu(rakete, "rakete", if rakete and grundVon(rakete) == "" then "Genug Schrott für den Start" else nil)
	-- Steht das Wichtigste, lohnt sich der Ausbau
	for _, id in { "mine", "flak", "tur" } do
		local z = zeileVon(id)
		if z and (ausbau(z)) == "" then dazu(z, "ausbau", z.danach, true) end
	end
	dazu(zeileVon("shd"), "bau", "Schützt deinen Kern")
	dazu(zeileVon("schrott"), "bau", "Für jeden im Team")
	for _, id in { "mine", "flak", "tur", "shd" } do
		local z = zeileVon(id)
		if z and (ausbau(z)) == "geld" then dazu(z, "ausbau", z.danach, true) end
	end
	return l
end
-- frisch: beim Aufklappen neu sortiert. Solange das Abteil offen ist, bleibt jeder Rat an seinem Platz, bis er nicht mehr stimmt – sonst kauft man aus Versehen das Falsche
local function raten(frisch: boolean)
	local alle = raeteSammeln()
	local geld = {}
	for _, r in alle do geld[r] = (if r.aus then ausbau(r.z) else grundVon(r.z)) == "" end
	local neue: { any } = {}
	local drin: { [string]: boolean } = {}
	local function key(r: Rat): string return r.z.id .. (if r.aus then "+" else "") end
	if not frisch then
		for i, r in RAT do
			if ratGilt(r) then
				neue[i] = r
				drin[key(r)] = true
			end
		end
	end
	-- höchstens vier aus der Liste nach Wichtigkeit; was man bezahlen kann, steht vorn
	local wahl: { Rat } = {}
	for _, r in alle do
		if #wahl < 4 and not drin[key(r)] then
			local doppelt = false -- dieselbe Ware nicht einmal zum Kaufen und einmal zum Ausbauen
			for _, x in wahl do if x.z == r.z then doppelt = true end end
			for i = 1, 4 do if neue[i] and neue[i].z == r.z then doppelt = true end end
			if not doppelt then table.insert(wahl, r) end
		end
	end
	local folge: { Rat } = {}
	local function gefahr(r: Rat): boolean return r.art == "rep" and kernAnteil() < 0.5 end -- der Kern ist in Gefahr: steht ganz vorn, auch wenn man noch sparen muss
	for _, r in wahl do if gefahr(r) then table.insert(folge, r) end end
	for _, bezahlbar in { true, false } do
		for _, r in wahl do if geld[r] == bezahlbar and not gefahr(r) then table.insert(folge, r) end end
	end
	local n = 1
	for i = 1, 4 do
		if not neue[i] and folge[n] then
			neue[i] = folge[n]
			n += 1
		end
	end
	local z: { Zeile } = {}
	table.clear(RAT)
	for i = 1, 4 do
		if neue[i] then
			table.insert(RAT, neue[i])
			table.insert(z, neue[i].z)
		end
	end
	if #RAT == 0 and ABTEILE[1].zeilen[1] then -- gerade geht gar nichts: Die erste Rakete nennt den Grund
		local erste = ABTEILE[1].zeilen[1]
		RAT[1], z[1] = { z = erste, aus = false, art = "rest", text = erste.text }, erste
	end
	ABTEILE[RATEN].zeilen = z
end
B.rat = RAT

-- ---------- Kaufen ----------
local druck: { [Zeile]: number } = {}
-- aus: ausbauen. Ohne aus kauft es; steht schon alles, baut es aus
function B.kaufen(i: number, aus: boolean?)
	local z = ABTEILE[B.abteil].zeilen[i]
	local s = seiten[B.abteil]
	if not B.offen or not z or not stand or not s then return end
	local e = s.zeilen[i]
	local jetzt = os.clock()
	if jetzt - (druck[z] or -9) < 0.25 or jetzt < (e.ab or 0) then return end -- Doppelklick; oder hier steht erst seit eben etwas anderes
	druck[z] = jetzt
	local grund = grundVon(z)
	if B.abteil == RATEN and RAT[i] and RAT[i].aus then aus = true end
	if z.aus and (aus or grund == "voll" or grund == "platz") then
		grund = ausbau(z)
		if aus or grund ~= "voll" then Aktion:FireServer("rkKauf", z.aus) end
	elseif z.kom then Aktion:FireServer("mehr", "komWahl", z.kom) else Aktion:FireServer("rkKauf", z.was) end -- der Server hat das letzte Wort; er meldet auch den Grund, wenn es nicht geht
	-- Rückmeldung sofort: geht es, leuchtet die Kachel auf, sonst zuckt sie nur
	for _, blitz in { e.blitz, D.blitz } do
		blitz.BackgroundColor3 = if grund == "" then GRUEN else ROT
		blitz.BackgroundTransparency = if grund == "" then 0.45 else 0.7
		Werk.tween(blitz, 0.45, { BackgroundTransparency = 1 })
	end
	if grund == "" then
		Ton.spiele("kauf")
		e.kasten.Size = UDim2.fromOffset(e.kg * 1.16, e.kg * 1.16)
		Werk.tween(e.kasten, 0.3, { Size = UDim2.fromOffset(e.kg, e.kg) }, Enum.EasingStyle.Back)
	else
		Ton.spiele("klick")
	end
end

-- ---------- Bilder ----------
local bauAn = false
local offeneBilder: { () -> () } = {}
local function bilderBauen() -- eines je Bild, damit das Aufklappen nicht ruckelt
	if bauAn then return end
	bauAn = true
	task.spawn(function()
		while #offeneBilder > 0 do
			local f = table.remove(offeneBilder, 1) :: () -> ()
			f()
			task.wait()
		end
		bauAn = false
	end)
end
-- Bild einer Ware in der jetzigen Stufe; wird sie höher oder steht hier etwas anderes, kommt ein neues. zuerst: vor allen, die noch warten
local function bildNeu(e: any, z: Zeile, stufe: number, zuerst: boolean?)
	local was = z.id .. stufe
	if e.bildStufe == was then return end
	e.bildStufe = was
	local function f()
		if not e.kasten.Parent or e.bildStufe ~= was then return end
		local alt = e.kasten:FindFirstChild("Bild3D")
		e.bild = bauBild(e.kasten, z.id, z.nr, stufe, stand and stand.rk.team or 0)
		e.bild.ImageTransparency = if e.matt then 0.55 else 0
		if alt then alt:Destroy() end
	end
	if zuerst then table.insert(offeneBilder, 1, f) else table.insert(offeneBilder, f) end
	bilderBauen()
end
local function matt(e: any, an: boolean) -- gerade nicht zu haben: Das Bild tritt zurück
	if e.matt == an then return end
	e.matt = an
	if e.bild then e.bild.ImageTransparency = if an then 0.55 else 0 end
end

-- ---------- Alle gegen alle: Wessen Kern sollen die Raketen treffen? „Von selbst“ nimmt den, der gerade vorn liegt ----------
-- Am Handy steht dort nur ein Knopf mit dem jetzigen Ziel; ein Tipp klappt die Auswahl auf
local function zielBauen(s: any, roll: any)
	local klein = masse.klein
	s.zielWort = schrift(roll, "Zielwort", "Ziel der Raketen", UDim2.new(), UDim2.new(), if klein then 11 else 13, WEISS, true)
	s.zielAuf = not klein
	if klein then
		local b = neu("TextButton", { Name = "Zielwahl", Text = "", AutoButtonColor = true, BackgroundColor3 = WEISS, BackgroundTransparency = Glas.KNOPF, BorderSizePixel = 0, ZIndex = 5, Selectable = false }, roll)
		rund(b, 10)
		s.zielKnopf = { b = b, farbe = neu("Frame", { Name = "Farbe", BackgroundColor3 = WEISS, BorderSizePixel = 0, Position = UDim2.fromOffset(6, 8), Size = UDim2.new(0, 5, 1, -16), ZIndex = 6 }, b) }
		rund(s.zielKnopf.farbe, 2)
		s.zielWort.Parent, s.zielWort.ZIndex = b, 6 -- steht klein über dem Namen im Knopf
		s.zielKnopf.name = schrift(b, "Name", "", UDim2.fromOffset(16, 20), UDim2.new(1, -24, 1, -24), 14, WEISS, true, 6)
		b.Activated:Connect(function()
			s.zielAuf = not s.zielAuf
			Ton.spiele("klick")
			B.legen()
		end)
	end
	s.ziele = {}
	for i = 0, RkAlle.ZAHL - 1 do
		local b = neu("TextButton", { Name = "Ziel" .. i, Text = "", AutoButtonColor = true, BackgroundColor3 = Werk.BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 5, Selectable = false }, roll)
		rund(b, 9)
		local z: any = { b = b, rand = Werk.strich(b, WEISS, 2, 1) }
		z.farbe = neu("Frame", { Name = "Farbe", BackgroundColor3 = WEISS, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 6), Size = UDim2.new(0, 5, 1, -12), ZIndex = 6 }, b)
		rund(z.farbe, 2)
		z.name = schrift(b, "Name", "", UDim2.fromOffset(12, 3), UDim2.new(1, -15, 0.5, -3), if klein then 11 else 12, WEISS, true, 6)
		z.name.TextSize, z.name.TextWrapped, z.name.TextTruncate = if klein then 11 else 12, false, Enum.TextTruncate.AtEnd
		z.stand = schrift(b, "Stand", "", UDim2.new(0, 12, 0.5, 0), UDim2.new(1, -15, 0.5, -3), 11, GRAU, true, 6)
		b.Activated:Connect(function()
			if masse.klein then s.zielAuf = false end
			B.zielen(z.nr)
			if masse.klein then B.legen() end
		end)
		s.ziele[i + 1] = z
	end
end
-- nr: Nummer der Stellung, false = von selbst
function B.zielen(nr: any)
	if nr == nil then return end
	Ton.spiele("klick")
	Aktion:FireServer("mehr", "rkZiel", nr)
end
-- Controller: Y nimmt das nächste Ziel in der Reihe
function B.zielWeiter()
	local rk = stand and stand.rk
	if not rk or not rk.alle then return end
	local l: { any } = { false }
	for i, x in rk.seiten do
		if not x.leer and i - 1 ~= rk.team then table.insert(l, i - 1) end
	end
	local da = table.find(l, if rk.wahl == nil then false else rk.wahl) or 1
	B.zielen(l[da % #l + 1])
end
local function zieleNeu(s: any)
	local rk = stand and stand.rk
	if not s.ziele or not rk or not rk.alle then return end
	local n = 1
	local function zeigen(nr: any, name: string, fest: boolean, unter: string, farbe: Color3, an: boolean)
		local z = s.ziele[n]
		n += 1
		if not z then return end
		z.nr = nr
		setze(z.b, "Visible", s.zielAuf)
		if z.fest ~= fest then
			z.fest = fest
			z.name.TextScaled = not fest -- lange Spielernamen enden mit „…“, statt winzig zu werden
			z.name:SetAttribute("Fest", if fest then true else nil) -- Spielernamen werden nie übersetzt
		end
		setze(z.name, "Text", name)
		setze(z.stand, "Text", unter)
		setze(z.farbe, "BackgroundColor3", farbe)
		setze(z.rand, "Transparency", if an then 0 else 1)
		setze(z.b, "BackgroundTransparency", if an then 0.1 else 0.45)
		if an and s.zielKnopf then
			s.zielKnopf.name:SetAttribute("Fest", if fest then true else nil)
			setze(s.zielKnopf.name, "Text", name)
			setze(s.zielKnopf.farbe, "BackgroundColor3", farbe)
		end
	end
	local jetzt = if rk.ziel then rk.seiten[rk.ziel + 1] else nil
	zeigen(false, "Von selbst", false, if rk.wahl == nil and jetzt then "Kern " .. zahl(jetzt.hp) else "", if jetzt then Hud.TEAM[rk.ziel + 1] else GRAU, rk.wahl == nil)
	for i, x in rk.seiten do
		if x.leer or i - 1 == rk.team then continue end
		zeigen(i - 1, tostring(x.name), true, if x.neu then "neu in " .. x.neu .. " s" elseif x.schutz then "geschützt " .. x.schutz .. " s" else "Kern " .. zahl(x.hp), Hud.TEAM[i], rk.wahl == i - 1)
	end
	for i = n, #s.ziele do
		s.ziele[i].nr = nil
		setze(s.ziele[i].b, "Visible", false)
	end
end

-- ---------- Kacheln ----------
-- Hinter Kacheln und Auswahl liegt tiefblaues Glas: Auf klarem Glas war die Schrift über der roten Bestie am Boden der Basis kaum zu lesen (in echtem Roblox gesehen)
local TIEF = rgb(10, 24, 58)
-- Eine Kachel: links das Bild, rechts Name und Preis (oder zwei Worte, warum nicht), unten rechts die Stufe. Mehr steht im großen Feld.
-- Bei „Empfohlen“ steht statt dessen der Anlass da und rechts gleich ein Knopf zum Kaufen.
local function kachelBauen(s: any, a: number, i: number): any
	local klein, A = masse.klein, ABTEILE[a]
	local f = neu("TextButton", { Name = "Zeile" .. i, Text = "", AutoButtonColor = true, BackgroundColor3 = WEISS, BackgroundTransparency = Glas.KARTE, BorderSizePixel = 0, ZIndex = 4, Selectable = false }, s.roll)
	rund(f, 11)
	local e: any = { f = f, rand = Werk.strich(f, A.farbe:Lerp(WEISS, 0.25), 2, 1) }
	e.blitz = neu("Frame", { Name = "Blitz", BackgroundColor3 = GRUEN, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, f)
	rund(e.blitz, 11)
	e.kasten = neu("Frame", { Name = "Bild", BackgroundColor3 = A.farbe, BackgroundTransparency = 0.55, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 40), ZIndex = 5 }, f)
	rund(e.kasten, 9)
	e.name = schrift(f, "Titel", "", UDim2.new(), UDim2.new(), if klein then 11 else 13, WEISS, true)
	if a == RATEN then
		e.text = schrift(f, "Anlass", "", UDim2.new(), UDim2.new(), if klein then 11 else 12, HELL, true)
		e.text.Font = Werk.NORMAL
		e.text.TextYAlignment = Enum.TextYAlignment.Top
		e.kauf = knopfBauen(f, "Sofort", GRUEN_TIEF, if klein then 13 else 16)
		e.kauf.b.Activated:Connect(function()
			B.waehlen(i)
			B.kaufen(i)
		end)
	else
		e.preis, e.preisK = schrottZahl(f, UDim2.new(), UDim2.fromOffset(60, 16), if klein then 12 else 14, 6)
		e.wort = schrift(f, "Lage", "", UDim2.new(), UDim2.new(), if klein then 11 else 12, GRAU, true, 6)
		-- drei Striche: so viele Stufen sind erreicht
		e.punkte = {}
		for j = 1, 3 do
			e.punkte[j] = neu("Frame", { Name = "Stand", BackgroundColor3 = WEISS, BorderSizePixel = 0, Visible = false, ZIndex = 8 }, f)
			rund(e.punkte[j], 2)
		end
		e.zahl = schrift(f, "Anzahl", "", UDim2.new(), UDim2.new(), 11, WEISS, nil, 8) -- so viele stehen schon
		e.zahl.BackgroundTransparency, e.zahl.BackgroundColor3, e.zahl.Visible = 0.25, Werk.BG, false
		e.zahl:SetAttribute("Fest", true)
		rund(e.zahl, 5)
	end
	if i <= 10 and not masse.touch then -- PC: Diese Taste kauft sofort
		e.taste = schrift(f, "Taste", tostring(i % 10), UDim2.fromOffset(5, 5), UDim2.fromOffset(15, 15), 11, WEISS, nil, 8)
		e.taste.BackgroundTransparency, e.taste.BackgroundColor3 = 0.2, Werk.BG
		e.taste:SetAttribute("Fest", true)
		rund(e.taste, 5)
	end
	f.Activated:Connect(function()
		if B.wahl ~= i then Ton.spiele("klick") end
		B.waehlen(i)
	end)
	return e
end
local function kopfzeile(s: any, name: string, text: string): any
	local l = schrift(s.roll, name, text, UDim2.new(), UDim2.new(), if masse.klein then 11 else 13, HELL, true)
	l.Visible = false
	return l
end
local function abteilBauen(a: number): any
	local roll = neu("ScrollingFrame", { Name = "Abteil" .. a, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(6, masse.oben), Size = UDim2.fromOffset(masse.links, masse.h), ScrollBarThickness = if masse.klein then 3 else 4,
		ScrollBarImageColor3 = ABTEILE[a].farbe, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false, ZIndex = 4 }, feld)
	local s: any = { roll = roll, zeilen = {}, folge = {}, rang = {} }
	if a == 1 and fuerAlle then zielBauen(s, roll) end
	for i = 1, if a == RATEN then 4 else #ABTEILE[a].zeilen do s.zeilen[i] = kachelBauen(s, a, i) end
	if a ~= RATEN then s.fertig = kopfzeile(s, "Fertig", "Fertig") end
	if a == 5 then s.kommando = kopfzeile(s, "Kommando", "Kommando") end
	return s
end
-- Wo steht welche Kachel? Gerechnet beim Aufklappen und Wechseln, nicht dauernd: Während man schaut, springt nichts.
-- Vorn steht, was gerade geht, dahinter gedimmt, was gerade nicht geht; ganz hinten als kleine Bilder, was fertig ausgebaut ist
local function ordnen(s: any, a: number)
	table.clear(s.folge)
	for i, z in ABTEILE[a].zeilen do s.rang[i] = if a == RATEN then 1 else lageVon(z).rang end
	for _, r in { 1, 2, 4, 3 } do
		for i in ABTEILE[a].zeilen do
			if s.rang[i] == r then table.insert(s.folge, i) end
		end
	end
end
local function kacheln(s: any, a: number)
	local klein, touch = masse.klein, masse.touch
	local luft = if klein then (if a == RATEN then 2 else 3) else 5
	local b = masse.links - (if klein then 7 else 10) -- links Platz für den Rahmen der gewählten Kachel, rechts daneben der Rollbalken
	local y = 2
	if s.ziele then
		local hoch = if touch then 44 else 36
		if s.zielKnopf then
			legen(s.zielWort, 16, 4, b - 24, 15)
			legen(s.zielKnopf.b, 2, y, b, 44)
			y += 44 + luft
		else
			legen(s.zielWort, 4, 0, b - 4, 18)
			y = 21
		end
		if s.zielAuf then
			local je = if b >= 280 then 4 else 2
			for i, z in s.ziele do
				legen(z.b, 2 + ((i - 1) % je) * (b + luft) / je, y + ((i - 1) // je) * (hoch + luft), (b + luft) / je - luft, hoch)
			end
			y += math.ceil(#s.ziele / je) * (hoch + luft) + 4
		end
	end
	if a == RATEN then
		local hoch = math.min(if klein then 44 else 92, math.floor((masse.h - 4 - 3 * luft) / 4))
		local kb = if b < 160 then 0 elseif b < 220 then 54 elseif klein then 66 else 92 -- ganz schmal: ohne eigenen Knopf, der große reicht
		for i, e in s.zeilen do
			legen(e.f, 2, y, b, hoch)
			local g = math.min(hoch - 8, if b < 220 then 30 else 66) -- nicht größer: Sonst wird „Raketenabwehr“ kleiner geschrieben als die anderen Namen
			e.kg, e.kasten.Size, e.kasten.Position = g, UDim2.fromOffset(g, g), UDim2.fromOffset(4 + g / 2 + (if klein then 0 else 3), hoch / 2)
			local x = g + (if klein then 8 else 14)
			if klein then
				legen(e.name, x, 2, b - x - kb - 3, 14)
				legen(e.text, x, 16, b - x - kb - 3, hoch - 17)
			else
				local oben = math.floor((hoch - 52) / 2)
				legen(e.name, x, oben, b - x - kb - 12, 20, 15)
				legen(e.text, x, oben + 21, b - x - kb - 12, hoch - oben - 23)
			end
			e.kauf.b.Visible = kb > 0
			knopfOrt(e.kauf, b - kb - (if klein then 0 else 7), if klein then 0 else math.floor((hoch - 52) / 2), kb, if klein then hoch else 52)
			y += hoch + luft
		end
		s.roll.CanvasSize = UDim2.fromOffset(0, y - luft + 2)
		return
	end
	local hoch = if touch or klein then 44 else 54
	local sp = math.max(1, math.floor((b + luft) / (150 + luft)))
	local kb = math.floor((b + luft) / sp) - luft
	local spalte, art = 0, 1
	local function zeileEnde()
		if spalte > 0 then y += (if art == 3 then 44 else hoch) + luft end
		spalte = 0
	end
	if s.fertig then s.fertig.Visible = false end
	for _, i in s.folge do
		local e, r = s.zeilen[i], s.rang[i]
		if r >= 3 and art ~= r then
			zeileEnde()
			local l = if r == 3 then s.fertig else s.kommando
			l.Visible = true
			legen(l, 6, y + 2, b - 8, 16)
			y += 20
		end
		art = r
		local zu = r == 3 -- nur das Bild
		local tb, th = if zu then 44 else kb, if zu then 44 else hoch
		local n = if zu then math.floor((b + luft) / (44 + luft)) else sp
		legen(e.f, 2 + spalte * (tb + luft), y, tb, th)
		local g = th - 8
		e.zu, e.kg, e.kasten.Size, e.kasten.Position = zu, g, UDim2.fromOffset(g, g), UDim2.fromOffset(4 + g / 2, th / 2)
		e.name.Visible = not zu
		local x = g + (if klein then 8 else 7)
		legen(e.name, x, if klein then 2 else 4, tb - x - 1, if th >= 54 then 27 else 24)
		legen(e.preisK, x, th - 19, tb - x - 30, 16)
		legen(e.wort, x, th - 19, tb - x - 4, 16)
		for j, p in e.punkte do
			p.Size = UDim2.fromOffset(if zu then 9 else 7, 4)
			p.Position = if zu then UDim2.fromOffset(tb / 2 - 16 + (j - 1) * 11, th - 9) else UDim2.fromOffset(tb - 31 + (j - 1) * 9, th - 12)
		end
		legen(e.zahl, 5 + g - 22, 5 + g - 15, 21, 13)
		spalte += 1
		if spalte >= n then zeileEnde() end
	end
	zeileEnde()
	s.roll.CanvasSize = UDim2.fromOffset(0, y - luft + 2)
end
function B.legen()
	local s = seiten[B.abteil]
	if not s or not stand then return end
	kacheln(s, B.abteil)
	zieleNeu(s)
end

-- ---------- Was dasteht ----------
local ROSA = rgb(255, 176, 150)
-- Zwei Worte, warum etwas gerade nicht geht (Kachel, halber Knopf); lang = ein ganzer Satz (breiter Knopf)
local function warumText(z: Zeile, l: any, lang: boolean): string
	if l.hat then return "Eingebaut" end
	if l.fertig then return if z.id == "stoer" then "Steht schon" else "Höchste Stufe" end
	if l.grund == "voll" and z.id == "rep" then return "Nicht nötig" end
	if l.voll and l.n > 1 then return "Alle stehen" end
	return (if lang then GRUND[l.grund] else KURZ[l.grund]) or KURZ[l.grund] or "–"
end
local function fehlt(preis: number): string
	return "Es fehlen " .. zahl(math.max(1, math.ceil(preis - stand.rk.schrott)))
end
local function kaufKnopf(k: any, z: Zeile, l: any, lang: boolean)
	local frei = z.kom ~= nil or l.hat or l.fertig or not (l.geht or l.grund == "geld")
	knopfNeu(k, if frei then nil else l.preis, l.geht,
		if l.geht then (if z.kom then "Wählen" elseif z.nr then "Starten" else "Kaufen")
			elseif l.warte > 0 then (if lang then GRUND.warte else l.warte .. " s") -- die Sekunden stehen im Satz darüber
			elseif l.grund == "geld" then fehlt(l.preis)
			else warumText(z, l, lang),
		l.grund == "geld", l.preis < z.preis)
end
local function ausKnopf(k: any, l: any)
	local frei = not (l.ausGeht or l.aus == "geld")
	knopfNeu(k, if frei then nil else l.ausPreis, l.ausGeht, if l.ausGeht then "Zu Stufe " .. l.stufe + 1 elseif l.aus == "geld" then fehlt(l.ausPreis) else KURZ[l.aus] or "–", l.aus == "geld", false)
end
local function punkteNeu(punkte: { any }, l: any, an: boolean)
	for j, p in punkte do
		setze(p, "Visible", an)
		setze(p, "BackgroundColor3", if j <= l.stufe then rgb(255, 214, 64) else WEISS)
		setze(p, "BackgroundTransparency", if j <= l.stufe then 0 else 0.72)
	end
end

-- Das große Feld: eine Ware, ein Satz, jetzt und danach, ein großer Knopf (zwei nur, wenn man wirklich beides tun kann)
local function feldNeu()
	local z = ABTEILE[B.abteil].zeilen[B.wahl]
	setze(D.f, "Visible", z ~= nil)
	if not z or not stand then return end
	local l = lageVon(z)
	local farbe = ABTEILE[ABTEIL_VON[z]].farbe
	setze(D.name, "Text", z.name)
	setze(D.kasten, "BackgroundColor3", farbe)
	if D.kasten.Visible then bildNeu(D, z, math.max(1, l.stufe), true) end
	-- der Satz: was es tut; nur wenn etwas Besonderes ist, steht das da
	local text, ton = z.text, HELL
	if l.emp > 0 then text, ton = "EMP! Abwehr liegt " .. l.emp .. " s lahm", ROSA
	elseif l.hat then text, ton = if fuerAlle then "Eingebaut" else "Eingebaut, gilt fürs ganze Team", GRUEN
	elseif l.grund == "voll" and z.id == "stoer" then text, ton = "Steht schon in deiner Basis", GRUEN
	elseif l.grund == "voll" and z.id == "netz" then text, ton = "Hängt über deinem Kern", GRUEN
	elseif l.grund == "voll" and z.id == "rep" then text, ton = "Dein Kern ist heil", GRUEN
	elseif l.gewaehlt and Gui.eingabe() == "tastatur" then text, ton = GRUND.gewaehlt, GRUEN
	elseif l.warte > 0 then text, ton = z.name .. "  (wieder in " .. l.warte .. " s)", ROSA end
	setze(D.text, "Text", text)
	setze(D.text, "TextColor3", ton)
	-- Werte jetzt und danach
	local jetzt, danach = z.werte or "", ""
	if l.q then
		jetzt = (if l.da then "Jetzt: " else "Stufe 1: ") .. Wa.zeile(l.q, math.max(1, l.stufe))
		danach = if l.stufe < 3 then "Danach: " .. Wa.zeile(l.q, math.max(1, l.stufe) + 1) else "Höchste Stufe erreicht"
	elseif z.hp then
		jetzt = (if l.da then "Jetzt: Leben " else "Stufe 1: Leben ") .. zahl(z.hp[math.max(1, l.stufe)])
		danach = if l.stufe < 3 then "Danach: " .. (z.danach or "") else "Höchste Stufe erreicht"
	end
	setze(D.jetzt, "Text", jetzt)
	setze(D.danach, "Text", danach)
	setze(D.jetzt, "TextColor3", farbe:Lerp(WEISS, 0.55))
	punkteNeu(D.punkte, l, z.aus ~= nil and l.da)
	setze(D.zahl, "Visible", l.max > 1)
	setze(D.name, "Size", UDim2.fromOffset(D.nameB - (if z.aus ~= nil and l.da then D.punkteB else 0) - (if l.max > 1 then 27 else 0), D.name.Size.Y.Offset)) -- Platz bis zu Stand und Anzahl
	setze(D.zahl, "Position", UDim2.fromOffset(if z.aus ~= nil and l.da then D.zahlX else D.zahlR, D.zahl.Position.Y.Offset))
	setze(D.zahl, "Text", l.n .. "/" .. l.max)
	-- Knöpfe: Ausbauen erst, wenn etwas dasteht; Kaufen nicht mehr, wenn alles steht
	local zweit = z.aus ~= nil and l.da and not l.fertig and l.stufe < 3
	local erst = not (zweit and l.voll)
	local m = D.masse
	local halb = if erst and zweit then math.floor((m.b - 5) / 2) else m.b
	setze(D.kauf.b, "Visible", erst)
	setze(D.aus.b, "Visible", zweit)
	if erst then
		knopfOrt(D.kauf, m.x, m.y, halb, m.h)
		kaufKnopf(D.kauf, z, l, not zweit)
	end
	if zweit then
		knopfOrt(D.aus, if erst then m.x + halb + 5 else m.x, m.y, halb, m.h)
		ausKnopf(D.aus, l)
	end
	local pad = Gui.eingabe() == "pad"
	setze(D.kauf.taste, "Visible", pad)
	setze(D.aus.taste, "Visible", pad)
	D.aus.taste.Text = if erst then "X" else "A"
end

-- Den Stand auf die Kacheln des offenen Abteils übertragen
local function kachelnNeu()
	local s = seiten[B.abteil]
	if not s or not stand then return end
	zieleNeu(s)
	local tasten = Gui.eingabe() == "tastatur"
	local A = ABTEILE[B.abteil]
	for i, e in s.zeilen do
		local z = A.zeilen[i]
		setze(e.f, "Visible", z ~= nil)
		if not z then continue end
		local l = lageVon(z)
		local hell = l.geht or l.ausGeht or l.gewaehlt
		local da = i == B.wahl
		setze(e.name, "Text", z.name)
		setze(e.name, "TextColor3", if hell or l.fertig then WEISS else GRAU)
		setze(e.f, "BackgroundColor3", if da then TIEF:Lerp(A.farbe, 0.4) else TIEF)
		setze(e.f, "BackgroundTransparency", if da then 0.4 elseif hell then 0.52 else 0.7)
		setze(e.rand, "Transparency", if da then 0 else 1)
		setze(e.kasten, "BackgroundColor3", ABTEILE[ABTEIL_VON[z]].farbe)
		setze(e.kasten, "BackgroundTransparency", if hell then 0.5 else 0.8)
		matt(e, not hell and not l.fertig)
		bildNeu(e, z, math.max(1, l.stufe))
		if e.taste then setze(e.taste, "Visible", tasten and not e.zu) end
		if e.kauf then -- Empfohlen
			local r = RAT[i]
			if e.war ~= z.id then
				if e.war then e.ab = os.clock() + 0.4 end
				e.war = z.id
			end
			setze(e.text, "Text", if r then r.text else z.text)
			if r and r.aus then ausKnopf(e.kauf, l) else kaufKnopf(e.kauf, z, l, false) end
			continue
		end
		-- Preis von dem, was man hier als Nächstes tut: kaufen, sonst ausbauen
		local aus = z.aus ~= nil and l.da and not l.geht and (l.ausGeht or (l.grund ~= "geld" and l.aus == "geld"))
		local grund = if aus then l.aus else l.grund
		local mitPreis = not z.kom and not l.fertig and (grund == "" or grund == "geld")
		setze(e.preisK, "Visible", mitPreis)
		setze(e.wort, "Visible", not mitPreis and not e.zu)
		if mitPreis then
			setze(e.preis, "Text", zahl(if aus then l.ausPreis else l.preis))
			setze(e.preis, "TextColor3", if grund == "" then (if not aus and l.preis < z.preis then rgb(190, 255, 130) else GOLD) else rgb(255, 150, 130))
		else
			setze(e.wort, "Text", if z.kom and l.geht then "Wählen" elseif l.warte > 0 then l.warte .. " s" else warumText(z, l, false))
			setze(e.wort, "TextColor3", if l.gewaehlt then GRUEN elseif z.kom and l.geht then WEISS else GRAU)
		end
		punkteNeu(e.punkte, l, z.aus ~= nil and l.da)
		setze(e.zahl, "Visible", l.max > 1 and l.n > 0 and not e.zu)
		setze(e.zahl, "Text", l.n .. "/" .. l.max)
	end
end

local function wahlZeigen() -- die gewählte Kachel ins Bild rollen
	local s = seiten[B.abteil]
	local e = s and s.zeilen[B.wahl]
	if not e then return end
	local y, hoch, h = e.f.Position.Y.Offset, e.f.Size.Y.Offset, masse.h
	local da = s.roll.CanvasPosition.Y
	if s.folge[1] == B.wahl then y, hoch = 0, e.f.Position.Y.Offset + hoch end -- ganz vorn: auch was darüber steht
	if y < da then s.roll.CanvasPosition = Vector2.new(0, y) elseif y + hoch > da + h then s.roll.CanvasPosition = Vector2.new(0, y + hoch - h) end
end
local gemerkt: { [number]: Zeile } = {} -- zuletzt gewählte Ware je Abteil
function B.waehlen(i: number)
	local z = ABTEILE[B.abteil].zeilen[i]
	if not z then return end
	B.wahl = i
	gemerkt[B.abteil] = z
	if not B.offen or not stand then return end
	kachelnNeu()
	feldNeu()
end

-- Reiter: das Zeichen der Gruppe in ihrer Farbe, darauf die Zahl der Waren, die man sich gerade leisten kann
local REIHE = { RATEN, 1, 2, 3, 4, 5 } -- „Empfohlen“ steht ganz vorn
local function leisteNeu()
	if not stand then return end
	local rk = stand.rk
	setze(L.schrott, "Text", zahl(rk.schrott))
	setze(L.plus, "Text", "+" .. rk.plus .. " / s")
	setze(L.plus, "TextColor3", if rk.endspurt then GRUEN else WEISS)
	local alle = 0
	for a, A in ABTEILE do
		local n = 0
		for i, z in A.zeilen do
			if a == RATEN then
				local r = RAT[i]
				if r and (if r.aus then ausbau(z) else grundVon(z)) == "" then n += 1 end
			elseif not z.kom and (grundVon(z) == "" or (z.aus and ausbau(z) == "")) then n += 1 end
		end
		if a ~= RATEN then alle += n end
		local k = L.reiter[a]
		local da = B.abteil == a
		setze(k.marke, "Visible", n > 0)
		setze(k.marke, "Text", tostring(n))
		setze(k.b, "BackgroundTransparency", if da then (if a == RATEN then 0.7 else 0.3) else 0.88)
		setze(k.rand, "Transparency", if da then 0.35 else 0.88)
		if k.da ~= da then
			k.da = da
			Glas.faerben(k.sym, if da then WEISS else A.farbe)
		end
	end
	local womit = Gui.eingabe()
	local kk = L.knopf
	setze(kk.marke, "Visible", alle > 0)
	setze(kk.marke, "Text", tostring(alle))
	setze(kk.b, "BackgroundColor3", if alle > 0 then rgb(34, 160, 88) else rgb(70, 78, 96))
	setze(kk.taste, "Visible", womit == "tastatur")
	setze(kk.pad, "Visible", womit == "pad")
	-- Welche Rakete steht bereit? Die teuerste, die man bezahlen kann; sonst füllt sich der Balken bis zur billigsten
	local best: Zeile? = nil
	for _, z in ABTEILE[1].zeilen do
		if grundVon(z) == "" then best = z end
	end
	local z: Zeile = best or ABTEILE[1].zeilen[1]
	if L.bereitId ~= z.id then
		L.bereitId = z.id
		local alt = L.bild:FindFirstChild("Bild3D")
		if alt then alt:Destroy() end
		table.insert(offeneBilder, function()
			if L.bereitId == z.id and not L.bild:FindFirstChild("Bild3D") then bauBild(L.bild, z.id, z.nr) end
		end)
		bilderBauen()
	end
	setze(L.bereit, "Text", if best then z.name else zahl(math.floor(rk.schrott)) .. " / " .. zahl(preisVon(z)))
	setze(L.bereit, "TextColor3", if best then WEISS else GOLD)
	setze(L.licht, "BackgroundColor3", if best then GRUEN else rgb(120, 40, 36))
	L.fuell.Size = UDim2.fromScale(if best then 1 else math.clamp(rk.schrott / preisVon(z), 0, 1), 1)
	setze(L.fuell, "BackgroundColor3", if best then GRUEN else GOLD)
	-- Kopfzeile des Menüs: eigener Schrott und wie es der Basis geht
	setze(L.kassenzahl, "Text", zahl(rk.schrott))
	setze(L.kassePlus, "Text", "+" .. rk.plus .. " / s")
	setze(L.kassePlus, "TextColor3", if rk.endspurt then GRUEN else HELL)
	if not masse.klein then setze(L.kassePlus, "Position", UDim2.fromOffset(46 + math.max(3, #L.kassenzahl.Text) * 15, 13)) end
	local my = rk.seiten[rk.team + 1]
	local teil = kernAnteil()
	setze(L.kernZahl, "Text", (if L.kernWeit then "Kern " else "") .. zahl(my.hp))
	L.kernFuell.Size = UDim2.fromScale(math.clamp(teil, 0, 1), 1)
	setze(L.kernFuell, "BackgroundColor3", if teil > 0.6 then rgb(74, 200, 96) elseif teil > 0.3 then Glas.ACHTUNG else ROT)
	-- Stufe der ganzen Basis: wächst mit allem, was das Team ausgibt
	local st = stand.mehr and stand.mehr.stufe
	setze(L.basis, "Visible", st ~= nil and not masse.klein)
	if st then
		setze(L.basisText, "Text", if st.ab then "Basis Stufe " .. st.n else "Basis Stufe " .. st.n .. " (voll)")
		L.basisFuell.Size = UDim2.fromScale(if st.ab then math.clamp((st.aus - st.von) / math.max(1, st.ab - st.von), 0, 1) else 1, 1)
	end
end

-- ---------- Platz ----------
-- PC und Controller: rechter Rand, zwischen der Abschuss-Liste und der Munition, höchstens bis kurz vor das Fadenkreuz. Handy und Tablet: linker
-- Rand, über dem Daumen zum Laufen (rechts liegen dort alle Knöpfe). Das offene Fenster nimmt den Platz der Leiste mit.
local function seitenWeg()
	for a, s in seiten do
		s.roll:Destroy()
		seiten[a] = nil
	end
end
local function innen(fb: number, fh: number) -- Kopfzeile, Reiter, Liste und Feld auf die Größe des Fensters legen
	local klein = masse.klein
	local w, rh, rand = 0, 0, 6
	L.zu.AnchorPoint = Vector2.new(1, 0)
	if klein then
		-- eine Zeile: Reiter (nur Bilder), Schrott und Kern, Schließen
		local zu = if fb >= 340 then 44 else 38
		local kasse = if fb >= 340 then math.min(150, fb - 12 - 6 * 46 - zu - 8) else 52
		w, rh = math.min(50, math.floor((fb - 2 * rand - zu - kasse - 8) / 6)), 44
		L.zu.Position, L.zu.Size = UDim2.new(1, -4, 0, 4), UDim2.fromOffset(zu, 44)
		local x, b = fb - zu - 8 - kasse, kasse - 2
		local weit = b > 100
		L.kernWeit = weit
		legen(L.kasse, x, 5, if weit then b - 46 else b, 18)
		L.kassePlus.Visible = weit
		if weit then legen(L.kassePlus, x + b - 46, 6, 46, 16, 11) end
		L.kernWort.Visible = false
		legen(L.kern, x, 27, b, 16)
		legen(L.kernZahl, 0, 0, b, 16, 11)
		L.kernZahl.TextXAlignment = Enum.TextXAlignment.Center
		legen(L.kernSpur, 0, 0, b, 16)
		masse.oben = 52
	else
		legen(L.kasse, 12, 7, 94, 30)
		L.kassePlus.Visible = true
		legen(L.kassePlus, 108, 12, 56, 20, 12)
		local stufe = if fb >= 560 then 128 else 104
		local x = 172
		local b = fb - x - stufe - 60
		L.kernWort.Visible = true
		L.kernWeit = false
		legen(L.kern, x, 6, b, 32)
		legen(L.kernWort, 0, 0, b * 0.6, 17, 12)
		legen(L.kernZahl, b * 0.5, 0, b * 0.5, 17, 13)
		L.kernZahl.TextXAlignment = Enum.TextXAlignment.Right
		legen(L.kernSpur, 0, 20, b, 8)
		legen(L.basis, x + b + 14, 6, stufe - 14, 32)
		L.zu.Position, L.zu.Size = UDim2.new(1, -6, 0, 6), UDim2.fromOffset(40, 34)
		w, rh = (fb - 2 * rand + 4) / 6, 50
		masse.oben = 46 + rh + 7
	end
	for n, a in REIHE do
		local k = L.reiter[a]
		legen(k.b, rand + (n - 1) * w, if klein then 4 else 46, w - (if not klein then 4 elseif w < 47 then 2 else 3), rh)
		local g = if klein then math.min(28, w - 8) else 26
		k.sym.Size = UDim2.fromOffset(g, g)
		k.sym.Position = UDim2.new(0.5, 0, if klein then 0.52 else 0.36, 0)
		k.wort.Visible = not klein
	end
	-- Liste links, Feld rechts
	local rechts = if klein then (if fb < 340 then 140 elseif fb < 450 then 176 else 184) elseif fb < 560 then 208 else 226
	masse.b, masse.h = fb - 2 * rand, fh - masse.oben - rand
	masse.links = masse.b - rechts - 6
	local h = masse.h
	legen(D.f, fb - rand - rechts, masse.oben, rechts, h)
	local p = if klein then 7 else 9
	local b = rechts - 2 * p
	local kh = if not klein then 54 elseif h < 170 then 40 else 46
	D.masse = { x = p - 2, y = h - kh - (if klein then 5 else 7), b = b + 4, h = kh }
	local y = 5
	local bildH = if klein then 0 else math.min(170, h - 196)
	D.kasten.Visible = bildH > 50
	if bildH > 50 then
		D.kasten.Position, D.kasten.Size = UDim2.fromOffset(6 + (rechts - 12) / 2, 6 + bildH / 2), UDim2.fromOffset(rechts - 12, bildH)
		D.bildStufe = nil
		y = bildH + 12
	end
	local eng = h < 170
	D.nameB, D.punkteB = b, if klein then 27 else 37
	legen(D.name, p, y, b - 58, if klein then 17 else 22, if klein then 14 else 17)
	for j, q in D.punkte do
		q.Position, q.Size = UDim2.fromOffset(rechts - p - (if klein then 25 else 34) + (j - 1) * (if klein then 9 else 12), y + (if klein then 7 else 9)), UDim2.fromOffset(if klein then 7 else 10, 5)
	end
	D.zahlX, D.zahlR = rechts - p - (if klein then 53 else 64), rechts - p - 26
	legen(D.zahl, rechts - p - (if klein then 56 else 64), y + (if klein then 1 else 3), 26, if klein then 15 else 16, if klein then 11 else 12)
	y += if klein then 19 else 25
	local th = if eng then 26 elseif klein then 39 else 46
	legen(D.text, p, y, b, th, if klein then 11 else 13)
	y += th + (if eng then 1 else 3)
	local wh = if eng then 13 elseif klein then 26 else 30
	legen(D.jetzt, p, y, b, wh, if klein then 11 else 12)
	legen(D.danach, p, y + wh + 1, b, wh, if klein then 11 else 12)
end
local function anordnen()
	local hud: any = leiste.Parent
	local g: Vector2 = hud.AbsoluteSize
	if g.X < 10 then return end
	local touch, klein = Gui.touch == true, Hud.klein
	local T: any = Hud.teile
	local function unten(o: any, sonst: number): number
		return if o then o.Position.Y.Offset + o.Size.Y.Offset else sonst
	end
	local b = if klein then 56 else 72
	local oben, hoch: number, links
	if touch then
		oben = if klein then 56 else math.floor(g.Y * 0.2 + 56) -- Tablet: unter dem Chatfenster
		hoch = if klein then 206 else 340
		links = true
	else
		oben = unten(T.feed, 131) + 8
		local muniOben = if T.muni then g.Y + T.muni.Position.Y.Offset - T.muni.Size.Y.Offset else g.Y - 74
		hoch = math.min(muniOben - 10 - oben, if klein then 260 else 372)
		links = false
	end
	local key = table.concat({ g.X, g.Y, b, oben, hoch, tostring(links) }, "|")
	if L.key == key then return end
	L.key = key
	leiste.AnchorPoint = Vector2.new(if links then 0 else 1, 0)
	leiste.Position = UDim2.new(if links then 0 else 1, if links then 8 else -16, 0, oben)
	local fb = if touch and klein then 516 elseif touch then math.min(600, g.X / 2 - 32) else math.min(640, g.X / 2 - 60)
	local fh = if touch then (if klein then 246 else 400) else math.max(hoch, math.min(g.Y - oben - 90, 540)) -- PC: darf bis zur Munition reichen, so passt mehr hinein
	if touch then
		-- nicht über die Lebensanzeige und nicht unter die Knöpfe rechts
		for _, name in { "leben", "muni", "sprint", "ducken", "zielen", "laden", "feuer", "nutzen", "kommando" } do
			local o = T[name]
			if not o then continue end
			local p, q = o.AbsolutePosition - hud.AbsolutePosition, o.AbsoluteSize
			if p.X < 8 + fb and p.X + q.X > 8 and p.Y + q.Y > oben and p.Y < oben + fh then
				if p.Y > oben + 150 and p.X < 208 then fh = p.Y - 6 - oben else fb = math.max(200, p.X - 14) end
			end
		end
		hoch = math.min(hoch, fh)
	end
	fb, fh = math.floor(fb), math.floor(fh)
	feld.AnchorPoint = leiste.AnchorPoint
	feld.Position = leiste.Position
	feld.Size = UDim2.fromOffset(fb, fh)
	-- Leiste innen: Schrott, Knopf zum Kaufen, bereite Rakete
	local kopf, fuss = if klein then 36 else 48, if klein then 58 else 84
	hoch = math.min(hoch, kopf + fuss + (if klein then 70 else 92)) -- ein Knopf statt dreier: Die Leiste ist kürzer geworden
	leiste.Size = UDim2.fromOffset(b, hoch)
	L.kopf.Size = UDim2.new(1, 0, 0, kopf)
	do
		local k, je = L.knopf, hoch - kopf - fuss
		k.b.Position = UDim2.fromOffset(5, kopf)
		k.b.Size = UDim2.new(1, -10, 0, je - 6)
		local s = math.floor(math.min(b - 26, je - 34))
		k.sym.Size = UDim2.fromOffset(s, s)
		k.sym.Position = UDim2.new(0.5, 0, 0.4, 0)
	end
	L.fuss.Position = UDim2.new(0, 5, 1, -fuss)
	L.fuss.Size = UDim2.new(1, -10, 0, fuss - 6)
	local mass = table.concat({ fb, fh, tostring(klein), tostring(touch) }, "|")
	if L.mass ~= mass then -- andere Größe: Die Kacheln werden neu gebaut
		L.mass = mass
		masse.klein, masse.touch = klein, touch
		innen(fb, fh)
		seitenWeg()
	end
end

-- neu: gerade aufgeklappt oder Abteil gewechselt – dann wird auch neu geordnet
local function abteilZeigen(frisch: boolean)
	local a = B.abteil
	if a == RATEN then raten(frisch) end
	if not seiten[a] then
		seiten[a] = abteilBauen(a)
		frisch = true
	end
	local s = seiten[a]
	for n, q in seiten do setze(q.roll, "Visible", n == a) end
	if frisch then
		if masse.klein then s.zielAuf = false end
		ordnen(s, a)
		kacheln(s, a)
		s.roll.CanvasPosition = Vector2.new(0, 0)
		-- zuletzt Gewähltes ist wieder gewählt, sonst das Erste
		local erster = 1 -- „Empfohlen“: der erste Rat, den man bezahlen kann
		if a == RATEN then
			for i = #RAT, 1, -1 do if (if RAT[i].aus then ausbau(RAT[i].z) else grundVon(RAT[i].z)) == "" then erster = i end end
		end
		B.wahl = if a == RATEN then erster else table.find(ABTEILE[a].zeilen, gemerkt[a]) or s.folge[1] or 1
	end
	B.wahl = math.clamp(B.wahl, 1, math.max(1, #ABTEILE[a].zeilen))
	kachelnNeu()
	feldNeu()
	leisteNeu()
	if frisch then wahlZeigen() end
end

-- ---------- Auf und zu ----------
local function darf(): boolean
	local s = Gui.stand -- (der eigene Stand kommt einen Augenblick später: siehe start)
	return stand ~= nil and s ~= nil and s.modus == "rk" and s.phase == "spiel" and not Gui.menuOffen and not Lenkbild.an and not B.kernWeg
end
B.kernWeg = false -- ein Kern ist gefallen und das Match entschieden: Hier gibt es nichts mehr zu kaufen
local STEUER = "BlechduellBasis"
-- Controller: Welche Kachel liegt in dieser Richtung? nil = dort ist keine mehr
local function nachbar(dx: number, dy: number): number?
	local s = seiten[B.abteil]
	local e = s and s.zeilen[B.wahl]
	if not e then return nil end
	local function mitte(f: any): (number, number) return f.Position.X.Offset + f.Size.X.Offset / 2, f.Position.Y.Offset + f.Size.Y.Offset / 2 end
	local x, y = mitte(e.f)
	local best, weit = nil :: number?, math.huge
	for _, i in s.folge do
		if i == B.wahl then continue end
		local p, q = mitte(s.zeilen[i].f)
		local vor, quer = (p - x) * dx + (q - y) * dy, math.abs((p - x) * dy) + math.abs((q - y) * dx)
		if vor < 6 or (dx ~= 0 and quer > 6) then continue end
		if vor * 100 + quer < weit then best, weit = i, vor * 100 + quer end
	end
	return best
end
local function weiter(um: number) -- nächster Reiter
	local n = table.find(REIHE, B.abteil) or 1
	B.zeigen(true, REIHE[(n - 1 + um) % #REIHE + 1])
end
local function steuern(_: string, zustand: Enum.UserInputState, ein: InputObject): Enum.ContextActionResult
	if zustand == Enum.UserInputState.Begin and B.offen then
		local k = ein.KeyCode
		local s = seiten[B.abteil]
		local function hin(i: number?)
			if not i then return end
			B.waehlen(i)
			wahlZeigen()
		end
		if k == Enum.KeyCode.DPadDown then hin(nachbar(0, 1) or (s and s.folge[1]))
		elseif k == Enum.KeyCode.DPadUp then hin(nachbar(0, -1) or (s and s.folge[#s.folge]))
		elseif k == Enum.KeyCode.DPadLeft or k == Enum.KeyCode.DPadRight then
			-- zur Seite in der Liste; am Rand weiter zum nächsten Abteil
			local um = if k == Enum.KeyCode.DPadRight then 1 else -1
			local i = nachbar(um, 0)
			if i then hin(i) else weiter(um) end
		elseif k == Enum.KeyCode.ButtonL1 then weiter(-1)
		elseif k == Enum.KeyCode.ButtonR1 then weiter(1)
		elseif k == Enum.KeyCode.ButtonA then B.kaufen(B.wahl)
		elseif k == Enum.KeyCode.ButtonX then B.kaufen(B.wahl, true)
		elseif k == Enum.KeyCode.ButtonY then B.zielWeiter()
		elseif k == Enum.KeyCode.ButtonB then B.zeigen(false) end
	end
	return Enum.ContextActionResult.Sink
end
function B.zeigen(an: boolean, abteil: number?)
	if an and not darf() then return end
	local anders = abteil ~= nil and abteil ~= B.abteil
	if abteil and ABTEILE[abteil] then B.abteil = abteil end
	local war = B.offen
	B.offen = an
	if not leiste then return end
	if an then
		anordnen()
		abteilZeigen(anders or not war)
	end
	local maus = an and Gui.eingabe() == "tastatur"
	fang.Visible = maus -- gibt den Mauszeiger frei; ein Klick daneben klappt zu, statt zu schießen
	B.maus = maus
	if war == an then
		if anders then Ton.spiele("klick") end
		return
	end
	feld.Visible = an
	Gui.kreuzZu = an and Gui.touch == true and leiste.Position.X.Offset + feld.Size.X.Offset > leiste.Parent.AbsoluteSize.X / 2 - 16 -- am Handy liegt das Menü darüber
	if stand and not Lenkbild.an and not B.kernWeg then leiste.Visible = not an end
	if Gui.touch then Hud.platzNeu() else Hud.toasts() end
	leisteNeu()
	if an then
		Ton.spiele("klick")
		if L.key then -- hat schon einen Platz
			local ziel = leiste.Position
			feld.Position = ziel + UDim2.fromOffset(if Gui.touch then -26 else 26, 0)
			Werk.tween(feld, 0.16, { Position = ziel })
		end
		-- Controller: Steuerkreuz, Schultertasten, A, B und X gehören jetzt dem Menü, der linke Stick läuft weiter
		pcall(function()
			CAS:BindActionAtPriority(STEUER, steuern, false, 3000, Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.ButtonL1, Enum.KeyCode.ButtonR1, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX)
			if fuerAlle then CAS:BindActionAtPriority(STEUER .. "Ziel", steuern, false, 3000, Enum.KeyCode.ButtonY) end
		end)
	else
		L.key = nil
		pcall(function()
			CAS:UnbindAction(STEUER)
			CAS:UnbindAction(STEUER .. "Ziel")
		end)
	end
	if Gui.touch then Hud.chat("basis", an) end
end
B.maus = false -- braucht das Menü gerade den Mauszeiger? (Main.client)

-- Neuer Stand vom Server (einmal je Sekunde und nach jedem Kauf)
function B.stand(s: any)
	local da = type(s) == "table" and s.modus == "rk" and s.phase == "spiel" and s.rk ~= nil and s.rk.seiten ~= nil and s.rk.seiten[1] ~= nil and s.rk.team ~= nil
	stand = if da then s else nil
	if not da then B.kernWeg = false end
	if da and not leiste then B.bauen() end
	if leiste then B.sicht() end
	if da and s.rk.team ~= masse.team then -- andere Seite: Die Bilder haben jetzt die andere Farbe
		masse.team = s.rk.team
		D.bildStufe = nil
		seitenWeg()
	end
	if da and zusatzZeilen(s.mehr ~= nil and s.mehr.art == "rk", s.alle == true) then
		seitenWeg()
		raten(true)
		L.bereitId = nil
	end
	if not da or not leiste then return end
	anordnen()
	if not B.offen then
		if B.abteil ~= RATEN then raten(false) end
		leisteNeu()
	else -- Bildschirm gedreht oder Fenster verkleinert: Dann sind die Kacheln weg und werden in der neuen Größe gebaut
		if B.abteil ~= RATEN then raten(false) end
		abteilZeigen(false)
	end
end
-- Leiste nur, wo man etwas mit ihr anfangen kann: im laufenden Match, nicht beim Lenken einer Rakete, nicht wenn ein Kern fällt
function B.sicht()
	local an = stand ~= nil and not Lenkbild.an and not B.kernWeg
	local zeig = an and not B.offen
	if leiste and leiste.Visible ~= zeig then
		leiste.Visible = zeig
		Hud.platzNeu()
	end
	if Gui.schrottText then setze(Gui.schrottText, "Visible", not an) end -- dieselbe Zahl steht schon in der Leiste
	if not an and B.offen then B.zeigen(false) end
end

local function feldBauen() -- das große Feld rechts
	D.f = neu("Frame", { Name = "Auswahl", BackgroundColor3 = TIEF, BackgroundTransparency = 0.48, BorderSizePixel = 0, ZIndex = 4 }, feld)
	rund(D.f, 13)
	Werk.strich(D.f, WEISS, 1, 0.82)
	D.blitz = neu("Frame", { Name = "Blitz", BackgroundColor3 = GRUEN, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, D.f)
	rund(D.blitz, 13)
	D.kasten = neu("Frame", { Name = "Bild", BackgroundColor3 = WEISS, BackgroundTransparency = 0.55, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 5 }, D.f)
	rund(D.kasten, 10)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(WEISS, rgb(92, 100, 124)) }, D.kasten)
	D.name = schrift(D.f, "Titel", "", UDim2.new(), UDim2.new(), 17, WEISS, true, 6)
	D.text = schrift(D.f, "Wirkung", "", UDim2.new(), UDim2.new(), 13, HELL, true, 6)
	D.jetzt = schrift(D.f, "Werte", "", UDim2.new(), UDim2.new(), 12, WEISS, true, 6)
	D.danach = schrift(D.f, "Danach", "", UDim2.new(), UDim2.new(), 12, rgb(140, 240, 168), true, 6)
	for _, l in { D.text, D.jetzt, D.danach } do
		l.Font = Werk.NORMAL
		l.TextYAlignment = if l == D.jetzt then Enum.TextYAlignment.Bottom else Enum.TextYAlignment.Top -- „Jetzt“ und „Danach“ stehen dicht untereinander
	end
	D.punkte = {}
	for j = 1, 3 do
		D.punkte[j] = neu("Frame", { Name = "Stand", BackgroundColor3 = WEISS, BorderSizePixel = 0, Visible = false, ZIndex = 8 }, D.f)
		rund(D.punkte[j], 2)
	end
	D.zahl = schrift(D.f, "Anzahl", "", UDim2.new(), UDim2.new(), 12, HELL, nil, 6)
	D.zahl:SetAttribute("Fest", true)
	D.kauf = knopfBauen(D.f, "Kaufen", GRUEN_TIEF, 18)
	D.kauf.b.Activated:Connect(function() B.kaufen(B.wahl) end)
	D.aus = knopfBauen(D.f, "Ausbauen", rgb(44, 120, 214), 18)
	D.aus.b.Activated:Connect(function() B.kaufen(B.wahl, true) end)
end

function B.bauen()
	local hud = Gui.schrottText.Parent
	fang = neu("TextButton", { Name = "BasisDaneben", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Modal = true, Visible = false, ZIndex = 1, Selectable = false }, hud)
	fang.Activated:Connect(function() B.zeigen(false) end)
	leiste = neu("Frame", { Name = "Basisleiste", Active = true, ZIndex = 3, Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(0, 0) }, hud) -- Ort und Größe setzt anordnen()
	Hud.menueLinks = function(): number
		if Gui.touch or not feld or not feld.Visible then return math.huge end
		return feld.Parent.AbsoluteSize.X + leiste.Position.X.Offset - feld.Size.X.Offset
	end
	-- am Handy richten sich Ansagen und Meldungen danach (Hud.frei); das Menü gleitet herein, es zählt sein Platz danach
	Hud.imWeg.basisleiste = { rang = 1, o = leiste }
	Hud.imWeg.basismenue = { rang = 1, o = function(): (number?, number, number, number)
		if not Gui.touch or not feld or not feld.Visible then return nil, 0, 0, 0 end
		local x, y = leiste.Position.X.Offset, leiste.Position.Y.Offset
		return x, y, x + feld.Size.X.Offset, y + feld.Size.Y.Offset
	end }
	Glas.tafel(leiste, 14, ROT)
	local kopf = neu("Frame", { Name = "Kopf", BackgroundTransparency = 1, ZIndex = 4 }, leiste)
	L.kopf = kopf
	local sym = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 5, 0.12, 0), Size = UDim2.new(0, 13, 0.46, 0), ZIndex = 5 }, kopf)
	Glas.symbol(sym, "schrott", 12, GOLD, 5)
	L.schrott = schrift(kopf, "Zahl", "0", UDim2.new(0, 20, 0.08, 0), UDim2.new(1, -24, 0.54, 0), 19, GOLD, true)
	L.plus = schrift(kopf, "Plus", "", UDim2.new(0, 5, 0.6, 0), UDim2.new(1, -10, 0.34, 0), 12, WEISS)
	L.plus:SetAttribute("Fest", true)
	do
		local b = neu("TextButton", { Name = "Kaufknopf", Text = "", AutoButtonColor = true, BackgroundColor3 = GRUEN, BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 4, Selectable = false }, leiste)
		rund(b, 10)
		neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(WEISS, rgb(150, 160, 172)) }, b)
		local k: any = { b = b, sym = Glas.symbol(b, "ausbau", 30, WEISS, 5) }
		schrift(b, "Wort", "Kaufen", UDim2.new(0, 2, 1, -20), UDim2.new(1, -4, 0, 16), 13, WEISS)
		k.marke = schrift(b, "Bezahlbar", "", UDim2.new(1, -17, 0, 0), UDim2.fromOffset(17, 17), 12, WEISS, nil, 7)
		k.marke.BackgroundTransparency, k.marke.BackgroundColor3 = 0, GRUEN:Lerp(Color3.new(0, 0, 0), 0.42)
		k.marke:SetAttribute("Fest", true)
		Werk.kreis(k.marke)
		do -- PC: Diese Taste klappt das Menü auf
			k.taste = schrift(b, "Taste", "B", UDim2.fromOffset(3, 3), UDim2.fromOffset(16, 16), 12, WEISS, nil, 7)
			k.taste.BackgroundTransparency, k.taste.BackgroundColor3 = 0.1, Werk.BG
			k.taste:SetAttribute("Fest", true)
			rund(k.taste, 4)
			-- Controller: ein kleines Steuerkreuz, der untere Arm leuchtet
			k.pad = neu("Frame", { Name = "Steuerkreuz", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 2), Size = UDim2.fromOffset(20, 20), Visible = false, ZIndex = 7 }, b)
			for i, r: any in { { 6, 0, 8, 20, Werk.BG }, { 0, 6, 20, 8, Werk.BG }, { 7, 1, 6, 7, WEISS }, { 1, 7, 7, 6, WEISS }, { 12, 7, 7, 6, WEISS }, { 7, 12, 6, 7, ROT } } :: { any } do
				local arm = neu("Frame", { BackgroundColor3 = r[5], BackgroundTransparency = if i <= 2 or i == 6 then 0 else 0.55, BorderSizePixel = 0, Position = UDim2.fromOffset(r[1], r[2]), Size = UDim2.fromOffset(r[3], r[4]), ZIndex = if i <= 2 then 7 else 8 }, k.pad)
				rund(arm, 2)
			end
		end
		b.Activated:Connect(function() B.zeigen(not B.offen) end)
		L.knopf = k
	end
	local fuss = neu("TextButton", { Name = "Bereit", Text = "", AutoButtonColor = true, BackgroundColor3 = WEISS, BackgroundTransparency = 0.86, BorderSizePixel = 0, ZIndex = 4, Selectable = false }, leiste)
	rund(fuss, 10)
	fuss.Activated:Connect(function() B.zeigen(not (B.offen and B.abteil == 1), 1) end) -- führt gleich zu den Raketen
	L.fuss = fuss
	L.bild = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -4, 1, -20), ZIndex = 5 }, fuss)
	L.licht = neu("Frame", { Name = "Licht", BackgroundColor3 = GRUEN, BorderSizePixel = 0, Position = UDim2.new(1, -12, 0, 5), Size = UDim2.fromOffset(7, 7), ZIndex = 8 }, fuss)
	Werk.kreis(L.licht)
	L.bereit = schrift(fuss, "Name", "", UDim2.new(0, 2, 1, -20), UDim2.new(1, -4, 0, 13), 12, WEISS, nil, 7)
	local _, f = Werk.balken(fuss, UDim2.new(0, 5, 1, -6), UDim2.new(1, -10, 0, 3), 0, GOLD, 6)
	L.fuell = f

	-- ---------- das Fenster ----------
	feld = neu("Frame", { Name = "Basismenue", Active = true, Visible = false, ZIndex = 3 }, hud)
	Glas.tafel(feld, 18, WEISS, 0.24)
	feld.BackgroundColor3 = rgb(56, 92, 164) -- klares, blaues Glas statt Grau
	local verlauf = feld:FindFirstChild("Verlauf")
	if verlauf then verlauf.Color = ColorSequence.new(WEISS, rgb(74, 88, 124)) end
	-- Licht, das oben über das Glas läuft
	local glanz = neu("Frame", { Name = "Glanz", BackgroundColor3 = WEISS, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 64), ZIndex = 3 }, feld)
	rund(glanz, 18)
	neu("UIGradient", { Rotation = 90, Transparency = Glas.kurve(0, 0.82, 0.5, 0.94, 1, 1) }, glanz)
	-- Kopfzeile, immer da: Schrott, Kern, Stufe der Basis
	L.kassenzahl, L.kasse = schrottZahl(feld, UDim2.new(), UDim2.fromOffset(60, 20), if Hud.klein then 15 else 24, 6)
	L.kassePlus = schrift(feld, "Plus", "", UDim2.new(), UDim2.new(), 12, HELL, true, 6)
	L.kassePlus:SetAttribute("Fest", true)
	L.kern = neu("Frame", { Name = "Kern", BackgroundTransparency = 1, ZIndex = 5 }, feld)
	L.kernWort = schrift(L.kern, "Wort", "Dein Kern", UDim2.new(), UDim2.new(), 12, HELL, true, 6)
	L.kernSpur, L.kernFuell = Werk.balken(L.kern, UDim2.new(), UDim2.fromOffset(60, 8), 0, GRUEN, 5)
	L.kernZahl = schrift(L.kern, "Zahl", "", UDim2.new(), UDim2.new(), 13, WEISS, nil, 8)
	L.basis = neu("Frame", { Name = "Basisstufe", BackgroundTransparency = 1, Visible = false, ZIndex = 5 }, feld)
	L.basisText = schrift(L.basis, "Stufe", "", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 17), 12, HELL, true, 6)
	local _, bf = Werk.balken(L.basis, UDim2.fromOffset(0, 20), UDim2.new(1, 0, 0, 8), 0, GOLD, 5)
	L.basisFuell = bf
	L.reiter = {}
	for a, A in ABTEILE do
		local b = neu("TextButton", { Name = "Reiter" .. a, Text = "", AutoButtonColor = true, BackgroundColor3 = A.farbe, BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 5, Selectable = false }, feld)
		rund(b, 12)
		local k: any = { b = b, rand = Werk.strich(b, WEISS, 1, 0.88), sym = Glas.symbol(b, A.zeichen, 26, A.farbe, 6) }
		k.wort = schrift(b, "Wort", A.name, UDim2.new(0, 3, 1, -17), UDim2.new(1, -6, 0, 14), 11, WEISS, nil, 6)
		k.marke = schrift(b, "Bezahlbar", "", UDim2.new(1, -18, 0, 2), UDim2.fromOffset(16, 16), 11, WEISS, nil, 8)
		k.marke.BackgroundTransparency, k.marke.BackgroundColor3 = 0, GRUEN:Lerp(Color3.new(0, 0, 0), 0.42)
		k.marke:SetAttribute("Fest", true)
		Werk.kreis(k.marke)
		b.Activated:Connect(function() B.zeigen(true, a) end)
		L.reiter[a] = k
	end
	local zu = neu("TextButton", { Name = "Zu", Text = "×", TextSize = 24, Font = Werk.FETT, TextColor3 = WEISS, BackgroundColor3 = WEISS, BackgroundTransparency = Glas.KNOPF, BorderSizePixel = 0, ZIndex = 6, Selectable = false }, feld)
	L.zu = zu
	zu:SetAttribute("Fest", true)
	rund(zu, 12)
	zu.Activated:Connect(function() B.zeigen(false) end)
	feldBauen()
	L.key, L.mass = nil, nil
	masse.klein, masse.touch = Hud.klein, Gui.touch == true
	innen(if masse.klein then 516 else 580, if masse.klein then 246 else 460) -- Anfangswerte, falls der Bildschirm noch keine Größe meldet
	anordnen()
end

local ZIFFERN: { [Enum.KeyCode]: number } = {
	[Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4, [Enum.KeyCode.Five] = 5,
	[Enum.KeyCode.Six] = 6, [Enum.KeyCode.Seven] = 7, [Enum.KeyCode.Eight] = 8, [Enum.KeyCode.Nine] = 9, [Enum.KeyCode.Zero] = 10,
}
function B.start(gui: any)
	Gui = gui
	gui.basismenue = B.zeigen -- Gui.menu(…, "rkshop") führt hierher
	Netz.holen("Stand").OnClientEvent:Connect(function(s: any) task.defer(B.stand, s) end) -- nach Gui.standNeu
	Netz.holen("Effekt").OnClientEvent:Connect(function(art: any, e: any)
		if art == "rkKern" and not (type(e) == "table" and e.alle) then
			B.kernWeg = true
			B.sicht()
		end
	end)
	table.insert(Lenkbild.beiWechsel, B.sicht)
	UIS.InputBegan:Connect(function(ein: InputObject, verarbeitet: boolean)
		if not B.offen or verarbeitet or UIS:GetFocusedTextBox() then return end
		local k = ein.KeyCode
		if ZIFFERN[k] then
			B.waehlen(ZIFFERN[k])
			B.kaufen(ZIFFERN[k])
		elseif k == Enum.KeyCode.Q then weiter(1) end
	end)
end

return B
