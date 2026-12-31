--!strict
-- Raketenkrieg: das Basis-Menü am Bildrand. Die schmale Leiste ist im Match immer da: eigener Schrott, der Knopf zum Kaufen (die Zahl daran sagt, wie viel
-- man sich gerade leisten kann) und die beste Rakete, die bereit ist. Ein Druck auf „Kaufen“ (Taste B, Steuerkreuz runter, Knopf BASIS) klappt das Fenster
-- am Rand auf; das Spiel läuft daneben weiter, laufen geht auch. Darin fünf Reiter, jeder in seiner Farbe, und je Ware eine Karte: Bild, Nutzen, was sie
-- jetzt und auf der nächsten Stufe kann, ein grüner Knopf zum Kaufen und einer zum Ausbauen – oder der Grund, warum es gerade nicht geht.
-- Gekauft wird mit den Tasten 1 bis 9 und 0, einem Klick, einem Tipp oder dem Steuerkreuz und A (X baut aus).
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
B.abteil = 1 -- 1 Raketen, 2 Verteidigung, 3 Luftabwehr, 4 Versorgung, 5 Verbesserungen
B.wahl = 1 -- Controller: gewählte Zeile
local neu, rund, zahl = Werk.neu, Werk.rund, Hud.zahl
local rgb = Color3.fromRGB
local WEISS, GRAU, ROT, GRUEN = Werk.WEISS, Werk.GRAU, Glas.AKZENT, Werk.GRUEN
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
-- Ohne „Extras“ (private Runde) gibt es die neuen Zeilen nicht. Alle gegen alle: Was eigene Plätze braucht, passt nicht in eine kleine Stellung
local ALLE: { { Zeile } } = {}
for a, A in ABTEILE do ALLE[a] = A.zeilen end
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
local L: any = {} -- Teile der Leiste
local seiten: { any } = {} -- je Abteil: Rollbereich und Zeilen
local stand: any = nil
local masse: { klein: boolean, touch: boolean, team: number? } = { klein = false, touch = false }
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
local function setze(o: any, was: string, wert: any)
	if o[was] ~= wert then o[was] = wert end
end
local function schrift(eltern: Instance, name: string, t: string, pos: UDim2, gr: UDim2, hoch: number, farbe: Color3?, links: boolean?, z: number?): any
	local l = Werk.text(eltern, t, pos, gr, hoch, farbe, z or 5, links)
	l.Name = name
	return l
end
local function schrottZahl(eltern: Instance, pos: UDim2, gr: UDim2, hoch: number, z: number): (any, any) -- Mutter und Zahl nebeneinander
	local k = neu("Frame", { Name = "Schrott", BackgroundTransparency = 1, Position = pos, Size = gr, ZIndex = z }, eltern)
	local s = neu("Frame", { BackgroundTransparency = 1, Size = UDim2.new(0, hoch, 1, 0), ZIndex = z }, k)
	Glas.symbol(s, "schrott", hoch - 1, GOLD, z)
	local l = schrift(k, "Zahl", "", UDim2.fromOffset(hoch + 3, 0), UDim2.new(1, -hoch - 3, 1, 0), hoch, GOLD, true, z)
	l:SetAttribute("Fest", true)
	return l, k
end

-- aus: der Knopf zum Ausbauen. Die ganze Karte und die Zifferntaste kaufen; steht schon alles, bauen sie aus
function B.kaufen(i: number, aus: boolean?)
	local z = ABTEILE[B.abteil].zeilen[i]
	local s = seiten[B.abteil]
	if not B.offen or not z or not stand or not s then return end
	local e = s.zeilen[i]
	local jetzt = os.clock()
	if jetzt - (e.druck or -9) < 0.25 then return end -- Doppelklick
	e.druck = jetzt
	local grund = grundVon(z)
	if z.aus and (aus or grund == "voll" or grund == "platz") then
		grund = ausbau(z)
		if aus or grund ~= "voll" then Aktion:FireServer("rkKauf", z.aus) end
	elseif z.kom then Aktion:FireServer("mehr", "komWahl", z.kom) else Aktion:FireServer("rkKauf", z.was) end -- der Server hat das letzte Wort; er meldet auch den Grund, wenn es nicht geht
	-- Rückmeldung sofort: geht es, leuchtet die Zeile auf, sonst zuckt sie nur
	e.blitz.BackgroundColor3 = if grund == "" then GRUEN else ROT
	e.blitz.BackgroundTransparency = if grund == "" then 0.35 else 0.6
	Werk.tween(e.blitz, 0.45, { BackgroundTransparency = 1 })
	if grund == "" then
		Ton.spiele("kauf")
		e.kasten.Size = UDim2.fromOffset(e.kb * 1.16, e.kh * 1.16)
		Werk.tween(e.kasten, 0.3, { Size = UDim2.fromOffset(e.kb, e.kh) }, Enum.EasingStyle.Back)
	else
		Ton.spiele("klick")
	end
end

local function wahlZeigen()
	local s = seiten[B.abteil]
	if not s then return end
	local pad = Gui.eingabe() == "pad"
	for i, e in s.zeilen do setze(e.rand, "Transparency", if pad and i == B.wahl then 0 else 1) end
	if pad and s.zeilen[B.wahl] then
		local y = s.zeilen[B.wahl].f.Position.Y.Offset
		local hoch = s.roll.AbsoluteSize.Y
		if y < s.roll.CanvasPosition.Y then
			s.roll.CanvasPosition = Vector2.new(0, y)
		elseif y + s.zeilen[B.wahl].hoch > s.roll.CanvasPosition.Y + hoch then
			s.roll.CanvasPosition = Vector2.new(0, y + s.zeilen[B.wahl].hoch - hoch)
		end
	end
end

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

-- Ein Knopf mit Preis: hell und farbig, wenn es geht; sonst dunkel, und der Grund steht in der zweiten Zeile
local function preisKnopf(f: any, name: string, y: number, b: number, h: number, farbe: Color3): any
	local klein = masse.klein
	local k: any = { farbe = farbe }
	k.b = neu("TextButton", { Name = name, Text = "", AutoButtonColor = true, BackgroundColor3 = farbe, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, y), Size = UDim2.fromOffset(b, h), ZIndex = 7, Selectable = false }, f)
	rund(k.b, 8)
	neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(WEISS, rgb(172, 180, 192)) }, k.b)
	local g = if klein then 14 else 16
	k.preis, k.preisK = schrottZahl(k.b, UDim2.new(0, 7, 0, 3), UDim2.new(1, -12, 0, h * 0.5 - 2), g, 8)
	k.tun = schrift(k.b, "Tun", "", UDim2.new(0, 5, 0.5, 1), UDim2.new(1, -10, 0.5, -4), if klein then 11 else 12, WEISS, nil, 8)
	return k
end
local STUMPF = rgb(58, 64, 80)
local function knopfNeu(k: any, preis: number, grund: string, tun: string, billig: boolean, frei: boolean?)
	local geht = grund == ""
	setze(k.b, "BackgroundColor3", if geht then k.farbe else STUMPF)
	setze(k.preisK, "Visible", not frei)
	setze(k.preis, "Text", zahl(preis))
	setze(k.preis, "TextColor3", if geht then WEISS elseif grund == "geld" then rgb(255, 150, 130) else GRAU)
	setze(k.tun, "Text", tun)
	setze(k.tun, "TextColor3", if geht and billig then rgb(220, 255, 160) elseif geht then WEISS else GRAU)
	setze(k.tun, "Position", if frei then UDim2.fromOffset(5, 3) else UDim2.new(0, 5, 0.5, 1))
	setze(k.tun, "Size", if frei then UDim2.new(1, -10, 1, -6) else UDim2.new(1, -10, 0.5, -4))
end

-- Alle gegen alle: Über den Raketen wählt man, wessen Kern sie treffen sollen. „Von selbst“ nimmt den, der gerade vorn liegt
local function zielBauen(s: any, roll: any): number
	local klein = masse.klein
	local hoch, kopf = if klein then 34 else 36, if klein then 16 else 20
	schrift(roll, "Zielwort", "Ziel der Raketen", UDim2.fromOffset(4, 0), UDim2.new(1, -8, 0, kopf - 2), if klein then 12 else 14, WEISS, true)
	s.ziele = {}
	for i = 0, RkAlle.ZAHL - 1 do
		local b = neu("TextButton", { Name = "Ziel" .. i, Text = "", AutoButtonColor = true, BackgroundColor3 = Werk.BG, BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 5, Selectable = false,
			Position = UDim2.new((i % 4) / 4, 2, 0, kopf + (i // 4) * (hoch + 4)), Size = UDim2.new(0.25, if i % 4 == 3 then -8 else -4, 0, hoch) }, roll)
		rund(b, 8)
		local z: any = { b = b, rand = Werk.strich(b, WEISS, 2, 1) }
		z.farbe = neu("Frame", { Name = "Farbe", BackgroundColor3 = WEISS, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 6), Size = UDim2.new(0, 5, 1, -12), ZIndex = 6 }, b)
		rund(z.farbe, 2)
		z.name = schrift(b, "Name", "", UDim2.fromOffset(12, 2), UDim2.new(1, -15, 0.55, -2), if klein then 11 else 13, WEISS, true, 6)
		z.stand = schrift(b, "Stand", "", UDim2.new(0, 12, 0.55, 0), UDim2.new(1, -15, 0.45, -3), if klein then 10 else 11, GRAU, true, 6)
		b.Activated:Connect(function() B.zielen(z.nr) end)
		s.ziele[i + 1] = z
	end
	return kopf + 2 * (hoch + 4) + 6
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
		setze(z.b, "Visible", true)
		if z.fest ~= fest then
			z.fest = fest
			z.name:SetAttribute("Fest", if fest then true else nil) -- Spielernamen werden nie übersetzt
		end
		setze(z.name, "Text", name)
		setze(z.stand, "Text", unter)
		setze(z.farbe, "BackgroundColor3", farbe)
		setze(z.rand, "Transparency", if an then 0 else 1)
		setze(z.b, "BackgroundTransparency", if an then 0.1 else 0.45)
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

local function abteilBauen(a: number): any
	local klein = masse.klein
	local A = ABTEILE[a]
	local oben = if klein then 46 else 88
	local roll = neu("ScrollingFrame", { Name = "Abteil" .. a, BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(6, oben), Size = UDim2.new(1, -8, 1, -oben - 6), ScrollBarThickness = if klein then 3 else 5,
		ScrollBarImageColor3 = A.farbe, ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false, ZIndex = 4 }, feld)
	local s: any = { roll = roll, zeilen = {} }
	local y = 0
	if a == 1 and fuerAlle then y = zielBauen(s, roll) end
	for i, z in A.zeilen do
		-- Karte: links das Bild auf der Farbe der Gruppe, in der Mitte Name, Nutzen und Werte, rechts die Knöpfe. Ohne Ausbau ist sie flacher
		local zwei = z.aus ~= nil
		-- Am kleinen Handy liegen die Werte als Streifen über die ganze Breite unter Bild und Knöpfen
		local streifen = if not klein then 0 elseif zwei then 29 elseif z.werte then 15 else 0
		local hoch = (if zwei then (if klein then 82 else 104) else (if klein then 58 else 74)) + streifen
		local kb, kh = if klein then 54 else 78, hoch - 10 - streifen
		local knopfB = if klein then 82 else 100
		local f = neu("TextButton", { Name = "Zeile" .. i, Text = "", AutoButtonColor = true, BackgroundColor3 = WEISS, BackgroundTransparency = Glas.KARTE, BorderSizePixel = 0, Position = UDim2.fromOffset(0, y), Size = UDim2.new(1, if klein then -5 else -8, 0, hoch), ZIndex = 4, Selectable = false }, roll)
		y += hoch + 5
		rund(f, 10)
		local rand = Werk.strich(f, A.farbe, 2, 1)
		local blitz = neu("Frame", { Name = "Blitz", BackgroundColor3 = GRUEN, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 5 }, f)
		rund(blitz, 10)
		local kasten = neu("Frame", { Name = "Bild", BackgroundColor3 = A.farbe, BackgroundTransparency = 0.5, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(5 + kb / 2, 5 + kh / 2), Size = UDim2.fromOffset(kb, kh), ZIndex = 5 }, f)
		rund(kasten, 8)
		neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(WEISS, rgb(70, 74, 88)) }, kasten)
		local e: any = { f = f, rand = rand, blitz = blitz, kasten = kasten, kb = kb, kh = kh, hoch = hoch }
		if i <= 10 then
			e.taste = schrift(f, "Taste", tostring(i % 10), UDim2.fromOffset(7, 7), UDim2.fromOffset(17, 17), 12, WEISS, nil, 8)
			e.taste.BackgroundTransparency, e.taste.BackgroundColor3 = 0.1, Werk.BG
			e.taste:SetAttribute("Fest", true)
			rund(e.taste, 4)
		end
		local x = kb + 12
		local w = UDim2.new(1, -x - knopfB - 10, 0, 0)
		local g = if klein then 11 else 12
		e.name = schrift(f, "Titel", z.name, UDim2.fromOffset(x, if klein then 4 else 6), w + UDim2.fromOffset(0, if klein then 16 else 19), if klein then 14 else 16, WEISS, true)
		e.name.TextWrapped = false
		local ty = if klein then 20 else 26
		local th = if klein then kh - 16 elseif zwei then 30 elseif z.werte then 28 else 42
		e.text = schrift(f, "Wirkung", z.text, UDim2.fromOffset(x, ty), w + UDim2.fromOffset(0, th), g, GRAU, true)
		e.text.Font = Werk.NORMAL
		e.text.TextYAlignment = Enum.TextYAlignment.Top
		if z.werte or zwei then -- Werte: „Jetzt“ und auf der nächsten Stufe „Danach“
			e.jetzt = schrift(f, "Werte", z.werte or "", if klein then UDim2.fromOffset(8, kh + 7) else UDim2.fromOffset(x, ty + th), if klein then UDim2.new(1, -14, 0, 14) else w + UDim2.fromOffset(0, 15), g, rgb(255, 196, 150), true)
			e.jetzt.Font = Werk.NORMAL
		end
		if zwei then
			e.danach = schrift(f, "Danach", "", if klein then UDim2.fromOffset(8, kh + 21) else UDim2.fromOffset(x, ty + th + 16), if klein then UDim2.new(1, -14, 0, 14) else w + UDim2.fromOffset(0, 15), g, rgb(130, 236, 160), true)
			e.danach.Font = Werk.NORMAL
			-- Drei Kästchen im Bild: so viele Stufen sind erreicht
			e.punkte = {}
			for j = 1, 3 do
				e.punkte[j] = neu("Frame", { Name = "Stand", BackgroundColor3 = WEISS, BackgroundTransparency = 0.7, BorderSizePixel = 0, Position = UDim2.fromOffset(10 + (j - 1) * (if klein then 12 else 15), kh - 4), Size = UDim2.fromOffset(if klein then 10 else 13, 5), ZIndex = 8 }, f)
				rund(e.punkte[j], 2)
			end
			e.zahl = schrift(f, "Anzahl", "", UDim2.fromOffset(kb - 27, 7), UDim2.fromOffset(29, 15), 12, WEISS, nil, 8) -- so viele stehen schon
			e.zahl.BackgroundTransparency, e.zahl.BackgroundColor3 = 0.25, Werk.BG
			e.zahl:SetAttribute("Fest", true)
			rund(e.zahl, 5)
		end
		local kh2 = if zwei then (kh - 4) / 2 else kh
		e.kauf = preisKnopf(f, "Kaufen", 5, knopfB, if zwei then kh2 else math.min(kh2, 56), rgb(34, 164, 90))
		e.kauf.b.Activated:Connect(function()
			B.wahl = i
			B.kaufen(i)
		end)
		if zwei then
			e.aus = preisKnopf(f, "Ausbauen", 9 + kh2, knopfB, kh2, rgb(44, 120, 214))
			e.aus.b.Activated:Connect(function()
				B.wahl = i
				B.kaufen(i, true)
			end)
		end
		f.Activated:Connect(function()
			B.wahl = i
			B.kaufen(i)
		end)
		s.zeilen[i] = e
	end
	roll.CanvasSize = UDim2.fromOffset(0, y - 5)
	return s
end
-- Bild einer Karte in der jetzigen Stufe; wird sie höher, kommt ein neues
local function bildNeu(e: any, z: Zeile, stufe: number)
	if e.bildStufe == stufe then return end
	e.bildStufe = stufe
	table.insert(offeneBilder, function()
		if not e.kasten.Parent or e.bildStufe ~= stufe then return end
		local alt = e.kasten:FindFirstChild("Bild3D")
		bauBild(e.kasten, z.id, z.nr, stufe, stand and stand.rk.team or 0)
		if alt then alt:Destroy() end
	end)
	bilderBauen()
end

-- Den Stand auf die Karten des offenen Abteils übertragen
local function zeilenNeu()
	local s = seiten[B.abteil]
	if not s or not stand then return end
	local rk = stand.rk
	zieleNeu(s)
	local my = rk.seiten[rk.team + 1]
	local tasten = Gui.eingabe() == "tastatur"
	for i, z in ABTEILE[B.abteil].zeilen do
		local e = s.zeilen[i]
		local grund = grundVon(z)
		local preis, name, text = preisVon(z), z.name, z.text
		local n, lv = wieviel(z)
		local w = warenstand(z)
		local q = if z.ware then Wa.LISTE[z.ware] else nil
		local warte = if w then w[5] else 0
		if z.id == "rep" and my.rep > 0 then warte = my.rep end
		if z.id == "netz" and stand.mehr and stand.mehr.netz then warte = stand.mehr.netz.warte end
		local hat = z.verb ~= nil and my.rkv ~= nil and my.rkv[z.verb] == true
		local gewaehlt = grund == "gewaehlt"
		local voll = grund == "voll" and (z.bau ~= nil or (q ~= nil and q.art == "hof"))
		local rot = false
		-- Zeile unter dem Namen: der Nutzen; nur wenn etwas nicht geht, das man nicht am Knopf sieht, steht da der Grund
		if hat then
			text = if fuerAlle then "Eingebaut" else "Eingebaut, gilt fürs ganze Team"
		elseif grund == "voll" and (z.id == "stoer" or z.id == "netz") then
			text = if z.id == "netz" then "Hängt über deinem Kern" else "Steht schon in deiner Basis"
		elseif grund == "voll" and z.id == "rep" then
			text = "Dein Kern ist heil"
		elseif gewaehlt then
			text = if tasten then GRUND.gewaehlt else "Gewählt"
		elseif warte > 0 and grund ~= "geld" and grund ~= "voll" then
			text, rot = z.name .. "  (wieder in " .. warte .. " s)", true
		elseif grund ~= "" and grund ~= "geld" and not voll then
			text, rot = GRUND[grund] or grund, true
		end
		if my.emp > 0 and z.bau and n > 0 and (B.abteil == 3 or z.bau == 1) then text, rot = "EMP! Abwehr liegt " .. my.emp .. " s lahm", true end
		setze(e.name, "Text", name)
		setze(e.text, "Text", text)
		setze(e.text, "TextColor3", if hat or gewaehlt then GRUEN elseif rot then rgb(255, 176, 150) else GRAU)
		local geht = grund == ""
		-- Werte jetzt und danach
		local stufe = if q and q.art == "hof" and n == 0 then 0 else lv
		if e.danach then
			if q then
				setze(e.jetzt, "Text", (if n > 0 or q.art == "rakete" then "Jetzt: " else "Stufe 1: ") .. Wa.zeile(q, math.max(1, stufe)))
				setze(e.danach, "Text", if stufe < 3 then "Danach: " .. Wa.zeile(q, math.max(1, stufe) + 1) else "Höchste Stufe erreicht")
			elseif z.hp then
				setze(e.jetzt, "Text", "Jetzt: Leben " .. zahl(z.hp[lv]))
				setze(e.danach, "Text", if lv < 3 then "Danach: " .. (z.danach or "") else "Höchste Stufe erreicht")
			end
			for j, p in e.punkte do
				setze(p, "BackgroundColor3", if j <= stufe then rgb(255, 214, 64) else Werk.BG)
				setze(p, "BackgroundTransparency", if j <= stufe then 0 else 0.25)
			end
			local max = if q then q.max else RD.BAUWERKE[z.bau :: number].max
			setze(e.zahl, "Visible", max > 1)
			setze(e.zahl, "Text", n .. "/" .. max)
		end
		bildNeu(e, z, math.max(1, stufe))
		-- Knöpfe
		local fehlt = "Es fehlen " .. zahl(math.max(1, math.ceil(preis - rk.schrott)))
		knopfNeu(e.kauf, preis, grund, if hat then "Eingebaut" elseif geht then (if z.kom then "Wählen" elseif z.nr then "Starten" else "Kaufen") elseif warte > 0 and grund ~= "voll" and grund ~= "geld" then warte .. " s" elseif grund == "geld" then fehlt elseif voll and n > 1 then "Alle stehen" elseif grund == "voll" and z.id == "rep" then "Nicht nötig" else KURZ[grund] or "–", preis < z.preis, z.kom ~= nil or hat or (voll and n > 0))
		if e.aus then
			local g2, p2 = ausbau(z)
			local fertig = stufe >= 3
			knopfNeu(e.aus, p2, g2, if fertig then "Höchste Stufe" elseif g2 == "" then "Zu Stufe " .. stufe + 1 elseif g2 == "geld" then "Es fehlen " .. zahl(math.max(1, math.ceil(p2 - rk.schrott))) else KURZ[g2] or "–", false, fertig)
		end
		setze(e.name, "TextColor3", if geht or hat or gewaehlt or n > 0 then WEISS else GRAU)
		setze(e.f, "BackgroundTransparency", if geht then 0.82 else 0.92)
		if e.taste then setze(e.taste, "Visible", tasten) end
	end
end

local function leisteNeu()
	if not stand then return end
	local rk = stand.rk
	setze(L.schrott, "Text", zahl(rk.schrott))
	setze(L.kassenzahl, "Text", zahl(rk.schrott))
	setze(L.plus, "Text", "+" .. rk.plus .. " / s")
	setze(L.plus, "TextColor3", if rk.endspurt then GRUEN else WEISS)
	local alle = 0
	for a, A in ABTEILE do
		local n = 0
		for _, z in A.zeilen do
			if not z.kom and (grundVon(z) == "" or (z.aus and ausbau(z) == "")) then n += 1 end
		end
		alle += n
		local k = L.reiter[a]
		local da = B.abteil == a
		setze(k.marke, "Visible", n > 0)
		setze(k.marke, "Text", tostring(n))
		setze(k.b, "BackgroundTransparency", if da then 0.35 else 0.86)
		if k.da ~= da then
			k.da = da
			Glas.faerben(k.sym, if da then WEISS else A.farbe)
		end
	end
	local womit = Gui.eingabe()
	local kk = L.knopf
	setze(kk.marke, "Visible", alle > 0)
	setze(kk.marke, "Text", tostring(alle))
	setze(kk.b, "BackgroundColor3", if B.offen then ROT elseif alle > 0 then rgb(34, 160, 88) else rgb(70, 78, 96))
	setze(kk.wort, "Text", if B.offen then "Schließen" else "Kaufen")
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
	-- Stufe der ganzen Basis: wächst mit allem, was das Team ausgibt
	local st = stand.mehr and stand.mehr.stufe
	setze(L.basis, "Visible", st ~= nil)
	setze(L.titel, "Size", UDim2.new(1, if st then -170 else -60, 0, 26)) -- lange Namen werden kleiner statt unter die Basis-Stufe zu laufen
	if st then
		setze(L.basisText, "Text", if st.ab then "Basis Stufe " .. st.n else "Basis Stufe " .. st.n .. " (voll)")
		L.basisFuell.Size = UDim2.fromScale(if st.ab then math.clamp((st.aus - st.von) / math.max(1, st.ab - st.von), 0, 1) else 1, 1)
	end
end

-- ---------- Platz ----------
-- PC und Controller: rechter Rand, zwischen der Abschuss-Liste und der Munition. Handy und Tablet: linker Rand, über dem Daumen zum Laufen
-- (rechts liegen dort alle Knöpfe). Das aufgeklappte Fenster sitzt neben der Leiste.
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
	-- Kleines Handy: Das offene Fenster nimmt den Platz der Leiste mit, der Schrott steht dann in seiner Kopfzeile
	local statt = klein and touch
	L.statt = statt
	local x0 = if statt then 0 else b + 6
	local fb = math.min(if klein then 316 else 384, g.X - x0 - 40)
	local fh = if touch then hoch + (if klein then 40 else 0) else math.max(hoch, math.min(g.Y - oben - 90, 520)) -- PC: darf bis zur Munition reichen, so passt mehr hinein
	if touch then
		-- Kleines Handy: nicht über die Lebensanzeige und nicht unter die Knöpfe rechts
		for _, name in { "leben", "muni", "sprint", "ducken", "zielen", "laden", "feuer", "nutzen", "kommando" } do
			local o = T[name]
			if not o then continue end
			local p, q = o.AbsolutePosition - hud.AbsolutePosition, o.AbsoluteSize
			if p.X < 8 + x0 + fb and p.X + q.X > 8 and p.Y + q.Y > oben and p.Y < oben + fh then
				if p.Y > oben + 150 and p.X < 8 + x0 + 200 then fh = p.Y - 6 - oben else fb = math.max(200, p.X - 14 - x0) end
			end
		end
		hoch = math.min(hoch, fh)
	end
	feld.AnchorPoint = leiste.AnchorPoint
	feld.Position = UDim2.new(if links then 0 else 1, if links then 8 + x0 else -16 - b - 6, 0, oben)
	feld.Size = UDim2.fromOffset(fb, fh)
	leiste.Size = UDim2.fromOffset(b, hoch)
	-- Leiste innen: Schrott, drei Abteile, bereite Rakete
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
	-- Fenster innen: PC und Tablet haben Titel und Reiter mit Namen untereinander, das kleine Handy nur eine Zeile aus Reitern
	local n = #ABTEILE
	local w = if klein then (fb - 12 - 38 - (if statt then 56 else 0)) / n else (fb - 12) / n
	L.kasse.Visible = statt
	L.kasse.Position = UDim2.new(1, -98, 0, 5)
	for a, k in L.reiter do
		k.b.Position = UDim2.fromOffset(6 + (a - 1) * w, if klein then 5 else 36)
		k.b.Size = UDim2.fromOffset(w - 4, if klein then 36 else 46)
		k.sym.Size = if klein then UDim2.fromOffset(24, 24) else UDim2.fromOffset(26, 26)
		k.sym.Position = UDim2.new(0.5, 0, if klein then 0.5 else 0.37, 0)
		k.wort.Visible = not klein
	end
	L.titel.Visible = not klein
	L.zu.Position = UDim2.new(1, -5, 0, 5)
	L.zu.Size = UDim2.fromOffset(36, if klein then 36 else 26)
	L.basis.Parent = if klein then leiste else feld
	L.basis.Position = if klein then UDim2.new(1, 0, 1, 4) else UDim2.new(1, -48, 0, 6)
	L.basis.Size = UDim2.fromOffset(if klein then b else 104, 22)
	L.basis.BackgroundTransparency = if klein then 0.45 else 1
	L.fuss.Position = UDim2.new(0, 5, 1, -fuss)
	L.fuss.Size = UDim2.new(1, -10, 0, fuss - 6)
	if masse.klein ~= klein or masse.touch ~= touch then -- andere Größe der Zeilen
		masse.klein, masse.touch = klein, touch
		for a, s in seiten do
			s.roll:Destroy()
			seiten[a] = nil
		end
	end
	L.titel.TextSize = if klein then 15 else 19
	L.titelMass.MaxTextSize = L.titel.TextSize
end

local function abteilZeigen()
	if not seiten[B.abteil] then seiten[B.abteil] = abteilBauen(B.abteil) end
	for a, s in seiten do setze(s.roll, "Visible", a == B.abteil) end
	L.titel.Text = ABTEILE[B.abteil].name
	L.titel.TextColor3 = ABTEILE[B.abteil].farbe:Lerp(WEISS, 0.45)
	B.wahl = math.clamp(B.wahl, 1, #ABTEILE[B.abteil].zeilen)
	zeilenNeu()
	leisteNeu()
	wahlZeigen()
end

-- ---------- Auf und zu ----------
local function darf(): boolean
	local s = Gui.stand -- (der eigene Stand kommt einen Augenblick später: siehe start)
	return stand ~= nil and s ~= nil and s.modus == "rk" and s.phase == "spiel" and not Gui.menuOffen and not Lenkbild.an and not B.kernWeg
end
B.kernWeg = false -- ein Kern ist gefallen und das Match entschieden: Hier gibt es nichts mehr zu kaufen
local STEUER = "BlechduellBasis"
local function steuern(_: string, zustand: Enum.UserInputState, ein: InputObject): Enum.ContextActionResult
	if zustand == Enum.UserInputState.Begin and B.offen then
		local k = ein.KeyCode
		local n = #ABTEILE[B.abteil].zeilen
		if k == Enum.KeyCode.DPadDown then
			B.wahl = B.wahl % n + 1
			wahlZeigen()
		elseif k == Enum.KeyCode.DPadUp then
			B.wahl = (B.wahl - 2) % n + 1
			wahlZeigen()
		elseif k == Enum.KeyCode.DPadLeft or k == Enum.KeyCode.DPadRight then
			B.zeigen(true, (B.abteil - 1 + (if k == Enum.KeyCode.DPadRight then 1 else #ABTEILE - 1)) % #ABTEILE + 1)
		elseif k == Enum.KeyCode.ButtonA then
			B.kaufen(B.wahl)
		elseif k == Enum.KeyCode.ButtonX then
			B.kaufen(B.wahl, true)
		elseif k == Enum.KeyCode.ButtonY then
			B.zielWeiter()
		elseif k == Enum.KeyCode.ButtonB then
			B.zeigen(false)
		end
	end
	return Enum.ContextActionResult.Sink
end
function B.zeigen(an: boolean, abteil: number?)
	if an and not darf() then return end
	if abteil then
		if abteil ~= B.abteil then B.wahl = 1 end
		B.abteil = abteil
	end
	local war = B.offen
	B.offen = an
	if not leiste then return end
	if an then
		anordnen()
		abteilZeigen()
	end
	local maus = an and Gui.eingabe() == "tastatur"
	fang.Visible = maus -- gibt den Mauszeiger frei; ein Klick daneben klappt zu, statt zu schießen
	B.maus = maus
	if war == an then return end
	feld.Visible = an
	if stand and not Lenkbild.an and not B.kernWeg then leiste.Visible = not (an and L.statt == true) end
	if Gui.touch then Hud.platzNeu() else Hud.toasts() end
	leisteNeu()
	if an then
		Ton.spiele("klick")
		if L.key then -- hat schon einen Platz
			local ziel = feld.Position
			feld.Position = ziel + UDim2.fromOffset(if Gui.touch then -26 else 26, 0)
			Werk.tween(feld, 0.16, { Position = ziel })
		end
		-- Controller: Steuerkreuz, A und B gehören jetzt dem Menü, der linke Stick läuft weiter
		pcall(function()
			CAS:BindActionAtPriority(STEUER, steuern, false, 3000, Enum.KeyCode.DPadUp, Enum.KeyCode.DPadDown, Enum.KeyCode.DPadLeft, Enum.KeyCode.DPadRight, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX)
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
		for a, q in seiten do
			q.roll:Destroy()
			seiten[a] = nil
		end
	end
	if da and zusatzZeilen(s.mehr ~= nil and s.mehr.art == "rk", s.alle == true) then
		for a, q in seiten do
			q.roll:Destroy()
			seiten[a] = nil
		end
		L.bereitId = nil
	end
	if not da or not leiste then return end
	anordnen()
	leisteNeu()
	if B.offen then
		if not seiten[B.abteil] then abteilZeigen() end -- Bildschirm gedreht oder Fenster verkleinert: Die Zeilen haben jetzt eine andere Größe
		zeilenNeu()
		wahlZeigen()
	end
end
-- Leiste nur, wo man etwas mit ihr anfangen kann: im laufenden Match, nicht beim Lenken einer Rakete, nicht wenn ein Kern fällt
function B.sicht()
	local an = stand ~= nil and not Lenkbild.an and not B.kernWeg
	local zeig = an and not (B.offen and L.statt == true)
	if leiste and leiste.Visible ~= zeig then
		leiste.Visible = zeig
		Hud.platzNeu()
	end
	if Gui.schrottText then setze(Gui.schrottText, "Visible", not an) end -- dieselbe Zahl steht schon in der Leiste
	if not an and B.offen then B.zeigen(false) end
end

function B.bauen()
	local hud = Gui.schrottText.Parent
	fang = neu("TextButton", { Name = "BasisDaneben", Text = "", AutoButtonColor = false, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Modal = true, Visible = false, ZIndex = 1, Selectable = false }, hud)
	fang.Activated:Connect(function() B.zeigen(false) end)
	leiste = neu("Frame", { Name = "Basisleiste", Active = true, ZIndex = 3, Position = UDim2.new(1, 0, 0, 0), Size = UDim2.fromOffset(0, 0) }, hud) -- Ort und Größe setzt anordnen()
	Hud.menueLinks = function(): number
		if Gui.touch or not feld or not feld.Visible then return math.huge end
		return feld.Parent.AbsoluteSize.X + leiste.Position.X.Offset - leiste.Size.X.Offset - 6 - feld.Size.X.Offset
	end
	-- am Handy richten sich Ansagen und Meldungen danach (Hud.frei); das Menü gleitet herein, es zählt sein Platz danach
	Hud.imWeg.basisleiste = { rang = 1, o = leiste }
	Hud.imWeg.basismenue = { rang = 1, o = function(): (number?, number, number, number)
		if not Gui.touch or not feld or not feld.Visible then return nil, 0, 0, 0 end
		local x, y = feld.Position.X.Offset, leiste.Position.Y.Offset
		return x, y, x + feld.Size.X.Offset, y + feld.Size.Y.Offset
	end }
	Glas.tafel(leiste, 14, ROT, Glas.FENSTER)
	local kopf = neu("Frame", { Name = "Kopf", BackgroundTransparency = 1, ZIndex = 4 }, leiste)
	L.kopf = kopf
	local sym = neu("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 5, 0.12, 0), Size = UDim2.new(0, 13, 0.46, 0), ZIndex = 5 }, kopf)
	Glas.symbol(sym, "schrott", 12, GOLD, 5)
	L.schrott = schrift(kopf, "Zahl", "0", UDim2.new(0, 20, 0.08, 0), UDim2.new(1, -24, 0.54, 0), 19, GOLD, true)
	L.plus = schrift(kopf, "Plus", "", UDim2.new(0, 5, 0.6, 0), UDim2.new(1, -10, 0.34, 0), 12, WEISS)
	L.schrott:SetAttribute("Fest", true)
	L.plus:SetAttribute("Fest", true)
	do
		local b = neu("TextButton", { Name = "Kaufknopf", Text = "", AutoButtonColor = true, BackgroundColor3 = GRUEN, BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = 4, Selectable = false }, leiste)
		rund(b, 10)
		neu("UIGradient", { Rotation = 90, Color = ColorSequence.new(WEISS, rgb(150, 160, 172)) }, b)
		local k: any = { b = b, sym = Glas.symbol(b, "ausbau", 30, WEISS, 5) }
		k.wort = schrift(b, "Wort", "Kaufen", UDim2.new(0, 2, 1, -20), UDim2.new(1, -4, 0, 16), 13, WEISS)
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
	local fuss = neu("TextButton", { Name = "Bereit", Text = "", AutoButtonColor = true, BackgroundColor3 = Werk.BG, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 4, Selectable = false }, leiste)
	rund(fuss, 10)
	fuss.Activated:Connect(function() B.zeigen(not (B.offen and B.abteil == 1), 1) end) -- führt gleich zu den Raketen
	L.fuss = fuss
	L.bild = neu("Frame", { Name = "Bild", BackgroundTransparency = 1, Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -4, 1, -20), ZIndex = 5 }, fuss)
	L.licht = neu("Frame", { Name = "Licht", BackgroundColor3 = GRUEN, BorderSizePixel = 0, Position = UDim2.new(1, -12, 0, 5), Size = UDim2.fromOffset(7, 7), ZIndex = 8 }, fuss)
	Werk.kreis(L.licht)
	L.bereit = schrift(fuss, "Name", "", UDim2.new(0, 2, 1, -20), UDim2.new(1, -4, 0, 13), 12, WEISS, nil, 7)
	local _, f = Werk.balken(fuss, UDim2.new(0, 5, 1, -6), UDim2.new(1, -10, 0, 3), 0, GOLD, 6)
	L.fuell = f
	feld = neu("Frame", { Name = "Basismenue", Active = true, Visible = false, ZIndex = 3 }, hud)
	Glas.tafel(feld, 14, ROT, 0.16) -- dichter als sonst: Dahinter läuft das Match weiter, und hier wird gelesen
	L.titel = neu("TextLabel", { Name = "Titel", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 5), Size = UDim2.new(1, -60, 0, 26), Text = "", TextSize = 19, TextScaled = true, Font = Werk.FETT, TextColor3 = WEISS, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, feld)
	L.titelMass = neu("UITextSizeConstraint", { MinTextSize = 9, MaxTextSize = 19 }, L.titel)
	-- rechts neben dem Titel: Stufe der Basis mit einem schmalen Balken bis zur nächsten
	L.basis = neu("Frame", { Name = "Basisstufe", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -48, 0, 6), Size = UDim2.fromOffset(104, 22), Visible = false, ZIndex = 4 }, feld)
	L.basis.BackgroundColor3, L.basis.BorderSizePixel = Werk.BG, 0
	rund(L.basis, 6)
	L.basisText = schrift(L.basis, "Stufe", "", UDim2.fromOffset(0, 0), UDim2.new(1, 0, 0, 14), 12, rgb(255, 190, 150))
	local _, bf = Werk.balken(L.basis, UDim2.new(0, 4, 0, 17), UDim2.new(1, -8, 0, 4), 0, GOLD, 5)
	L.basisFuell = bf
	-- Reiter: das Zeichen der Gruppe in ihrer Farbe, darauf die Zahl der Waren, die man sich gerade leisten kann
	L.reiter = {}
	for a, A in ABTEILE do
		local b = neu("TextButton", { Name = "Reiter" .. a, Text = "", AutoButtonColor = true, BackgroundColor3 = A.farbe, BackgroundTransparency = 0.86, BorderSizePixel = 0, ZIndex = 5, Selectable = false }, feld)
		rund(b, 9)
		local k: any = { b = b, sym = Glas.symbol(b, A.zeichen, 20, A.farbe, 6) }
		k.wort = schrift(b, "Wort", A.name, UDim2.new(0, 2, 1, -15), UDim2.new(1, -4, 0, 12), 10, WEISS, nil, 6)
		k.marke = schrift(b, "Bezahlbar", "", UDim2.new(1, -15, 0, -3), UDim2.fromOffset(16, 16), 11, WEISS, nil, 8)
		k.marke.BackgroundTransparency, k.marke.BackgroundColor3 = 0, GRUEN:Lerp(Color3.new(0, 0, 0), 0.42)
		k.marke:SetAttribute("Fest", true)
		Werk.kreis(k.marke)
		b.Activated:Connect(function() B.zeigen(true, a) end)
		L.reiter[a] = k
	end
	local zu = neu("TextButton", { Name = "Zu", Text = "×", TextSize = 22, Font = Werk.FETT, TextColor3 = WEISS, BackgroundColor3 = WEISS, BackgroundTransparency = Glas.KNOPF, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -6, 0, 4), Size = UDim2.fromOffset(34, 24), ZIndex = 6, Selectable = false }, feld)
	L.zu = zu
	L.kassenzahl, L.kasse = schrottZahl(feld, UDim2.new(1, -98, 0, 5), UDim2.fromOffset(56, 36), 15, 6)
	zu:SetAttribute("Fest", true)
	rund(zu, 8)
	zu.Activated:Connect(function() B.zeigen(false) end)
	L.key = nil
	masse.klein, masse.touch = Hud.klein, Gui.touch == true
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
			B.wahl = ZIFFERN[k]
			B.kaufen(ZIFFERN[k])
		elseif k == Enum.KeyCode.Q then
			B.zeigen(true, B.abteil % #ABTEILE + 1)
		end
	end)
end

return B
