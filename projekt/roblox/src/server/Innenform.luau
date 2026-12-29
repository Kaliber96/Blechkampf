--!strict
-- Außenformen der begehbaren Häuser (Innen.luau): Jedes Haus einer Karte sieht von außen anders aus, nur Spiegelpaare gleichen sich.
-- FORM[Kartenname][Einrichtung] = { wand = Stoffe der festen Wandstücke, bau = Sockel, Ecken, Band, Dach und das große Erkennungsstück }.
-- Karten ohne Eintrag behalten das einfache Haus aus Innen.rohbau.
-- Regeln: Die festen Wände (Innen.QUADER), Türen und Fenster bleiben, wie sie sind; hier kommt nur Zierde ohne Körper dazu. Unter 9 Studs Höhe steht
-- nichts mehr als 0,6 vor und nichts vor einer Tür oder einem Fenster. Keine Schrift.
-- Maße: Mitte des Hauses = 0, Boden = 0, X entlang der langen Seite (Wand mit dem Blickfang bei −12), Türen bei Z = ±9, Oberkante der Wände 11,6.
-- Zg.schmuck: auf „Niedrig“ weg (Dach, Sockel und Erkennungsstück bleiben). Zg.fein: nur auf „Hoch“.
local RS = game:GetService("ReplicatedStorage")
local ID = require(RS.Shared.InnenDaten)
local Zg = require(script.Parent.Innenzeug)
local M = Enum.Material
local c = Color3.fromRGB
local PI = math.pi
local K, V, S, R, Q, B, T = Zg.K, Zg.V, Zg.S, Zg.R, Zg.Q, Zg.B, Zg.T
local L, H = ID.LANG / 2, ID.HOCH
local Z = ID.BREIT / 2
local SEITEN = { -1, 1 }

type Stoff = { any } -- Farbe, Material, dazu wenn gewünscht der Name des Kartenstoffs
export type Form = { wand: { [string]: Stoff }, dachton: Color3?, bau: (b: CFrame) -> () }

local F: { [string]: { [string]: Form } } = {}

-- ---------- Bausteine ----------
-- Sockel ringsum, an den Türen offen
local function sockel(h: number, s: Stoff)
	for _, v in SEITEN do
		for _, u in SEITEN do K(7.86, h, 0.9, u * 8.57, 0, v * (Z + 0.05), s[1], s[2]) end
		K(0.9, h, 17.16, v * (L + 0.05), 0, 0, s[1], s[2])
	end
end
-- Eckquader oder Eckpfosten auf dem Sockel
local function ecken(von: number, dick: number, vor: number, s: Stoff)
	Zg.schmuck(true)
	for _, u in SEITEN do for _, v in SEITEN do K(dick, H + 0.3 - von, dick, u * (L + vor - dick / 2), von, v * (Z + vor - dick / 2), s[1], s[2]) end end
	Zg.schmuck(false)
end
-- Abgesetztes Band über Türen und Fenstern
local function band(h: number, vor: number, s: Stoff)
	Zg.schmuck(true)
	for _, v in SEITEN do K(ID.LANG + 1.06, h, 0.9, 0, ID.STURZ + 0.02, v * (Z + vor - 0.45), s[1], s[2]) end
	Zg.schmuck(false)
end
-- Ab hier: an der Außenseite der Wand mit dem Blickfang (+Z zeigt nach draußen, X an der Wand entlang)
local function anBlickwand(b: CFrame) Zg.grund(b * CFrame.new(-L, 0, 0) * CFrame.Angles(0, -PI / 2, 0)) end

-- ---------- Kirschgarten ----------
local KHOLZ: Stoff = { c(112, 74, 54), M.Wood }
local KPUTZ: Stoff = { c(236, 226, 204), M.Concrete, "BD_Beton" }
local KBRETT: Stoff = { c(150, 104, 72), M.WoodPlanks, "BD_Kistenholz" }
local KSTEIN: Stoff = { c(140, 138, 134), M.Concrete }
local PAPIER = c(255, 236, 196)
F.Kirschgarten = {
	-- Teehaus: zwei Dächer übereinander, dazwischen ein Geschoss aus Papierfenstern, obenauf ein riesiger Teekessel, am Giebel ein Mondfenster
	teehaus = {
		wand = { wand = KPUTZ, pfosten = KHOLZ, bruestung = KBRETT },
		bau = function(b)
			local ziegel, rand = c(74, 92, 102), c(52, 62, 70)
			sockel(1.1, KSTEIN)
			ecken(1.1, 1.3, 0.38, KHOLZ)
			band(0.6, 0.5, KHOLZ)
			K(26.8, 0.5, 21, 0, 11.35, 0, rand, M.Wood)
			for _, v in SEITEN do V(26, 2.5, 6.3, 0, 11.85, v * 7.15, ziegel, M.RoofShingles, if v > 0 then PI else 0) end
			K(21, 4.6, 8, 0, 11.7, 0, PAPIER)
			K(23.6, 0.45, 11.4, 0, 16.1, 0, rand, M.Wood)
			for _, v in SEITEN do V(23, 2.9, 5.4, 0, 16.55, v * 2.7, ziegel, M.RoofShingles, if v > 0 then PI else 0) end
			Q(24.4, 0.9, 0, 19.4, 0, rand, M.Wood)
			-- der Kessel
			local eisen = c(58, 146, 138)
			B(5.4, 0, 21.8, 0, eisen, M.Metal)
			S(0.6, 3, 0, 24, 0, c(44, 112, 108), M.Metal)
			T(2, 21.2, 0, 4.6, 23.6, 0, 1, eisen, M.Metal)
			Zg.fein(true)
			B(1.2, 0, 25, 0, c(206, 150, 70), M.Metal)
			Zg.fein(false)
			anBlickwand(b)
			Zg.schmuck(true)
			R(0.4, 7.4, 0, 5.1, 0.22, KHOLZ[1], M.Wood)
			R(0.4, 6.4, 0, 5.1, 0.3, PAPIER)
			K(0.4, 6.9, 0.3, 0, 1.65, 0.42, KHOLZ[1], M.Wood)
			Zg.schmuck(false)
		end,
	},
	-- Schirmwerkstatt: das ganze Dach ist ein aufgespannter Papierschirm, am Giebel ein großer Fächer
	schirme = {
		wand = { wand = KBRETT, pfosten = KPUTZ, sturz = KPUTZ, bruestung = KBRETT },
		bau = function(b)
			local rosa, hell = c(238, 122, 158), c(252, 236, 222)
			sockel(0.8, KSTEIN)
			ecken(0.8, 1.1, 0.34, KHOLZ)
			band(0.5, 0.45, { c(96, 160, 160), M.Wood })
			K(24.9, 0.5, 18.9, 0, 11.35, 0, KHOLZ[1], M.Wood)
			for i, d in { 24.4, 19.6, 14.4, 9, 4 } do S(1.75, d, 0, 10.15 + i * 1.7, 0, if i % 2 == 1 then rosa else hell) end
			S(2.4, 0.9, 0, 20.2, 0, KHOLZ[1], M.Wood)
			B(1.7, 0, 23.2, 0, c(246, 196, 92))
			anBlickwand(b)
			Zg.schmuck(true)
			R(0.3, 8, 0, 5.2, 0.17, rosa)
			R(0.34, 5.6, 0, 5.2, 0.23, hell)
			Zg.schmuck(false)
		end,
	},
}

-- ---------- Werkhalle ----------
local WZIEGEL: Stoff = { c(172, 122, 100), M.Brick, "BD_Backstein" }
local WBETON: Stoff = { c(158, 154, 146), M.Concrete, "BD_BetonFleck" }
local WSTAHL: Stoff = { c(82, 88, 98), M.Metal }
local WROST: Stoff = { c(120, 92, 78), M.CorrodedMetal, "BD_Rostlauf" }
local GELB = c(232, 172, 54)
F.Werkhalle = {
	-- Getriebehalle: Sägezahndach mit warm leuchtenden Fensterbändern, am Giebel ein Zahnrad, so hoch wie die Wand
	getriebe = {
		wand = { wand = WZIEGEL, sturz = WROST, bruestung = WBETON },
		bau = function(b)
			sockel(1.4, WBETON)
			ecken(1.4, 1.3, 0.38, WSTAHL)
			band(0.6, 0.5, WSTAHL)
			K(25.4, 0.8, 19.4, 0, 11.35, 0, WSTAHL[1], M.Metal)
			for i = -1, 1 do
				V(18.8, 4.6, 7.9, i * 8.1, 12.15, 0, c(104, 118, 122), M.Metal, PI / 2)
				K(0.3, 2.9, 17, i * 8.1 + 3.92, 12.95, 0, c(255, 184, 98))
			end
			S(9, 1.7, -9.6, 12, 7.2, WZIEGEL[1], M.Brick)
			anBlickwand(b)
			-- ein Balken durch die Mitte ergibt zwei Zähne
			Zg.schmuck(true)
			for i = 0, 4 do K(1.6, 9, 0.38, 0, 1.75, 0.22, GELB, M.Metal, nil, nil, i * PI / 5) end
			Zg.schmuck(false)
			R(0.5, 7.2, 0, 6.25, 0.27, GELB, M.Metal)
			R(0.5, 2.8, 0, 6.25, 0.33, WSTAHL[1], M.Metal)
		end,
	},
	-- Presswerk: gewölbtes Blechdach, darauf steht die Presse noch einmal in Groß mit einem glühenden Block
	presse = {
		wand = { wand = WBETON, sturz = WZIEGEL, bruestung = WZIEGEL, stirn = WZIEGEL },
		bau = function(b)
			local blech = c(128, 92, 76)
			sockel(1, WSTAHL)
			ecken(1, 1.5, 0.45, WROST)
			band(0.5, 0.52, { GELB, M.Metal })
			K(25.2, 0.7, 19.2, 0, 11.35, 0, WSTAHL[1], M.Metal)
			for _, v in SEITEN do
				V(24.6, 2.4, 2.8, 0, 12.05, v * 8, blech, M.CorrodedMetal, if v > 0 then PI else 0)
				V(24.6, 1.3, 6.6, 0, 14.45, v * 3.3, blech, M.CorrodedMetal, if v > 0 then PI else 0)
			end
			K(24.6, 2.4, 13.2, 0, 12.05, 0, blech, M.CorrodedMetal)
			for _, u in SEITEN do S(7.8, 1.5, u * 4.6, 13.6, 0, c(168, 176, 188), M.Metal) end
			K(12.4, 2.4, 3.6, 0, 20.9, 0, GELB, M.Metal)
			S(1.8, 2.4, 0, 19.3, 0, c(168, 176, 188), M.Metal)
			K(5, 2.6, 3, 0, 15.5, 0, c(255, 128, 42), M.Neon)
			anBlickwand(b)
			Zg.schmuck(true)
			for _, u in SEITEN do K(1.1, 10.2, 0.6, u * 3.6, 1, 0.25, WROST[1], M.CorrodedMetal) end
			K(6.1, 0.9, 0.5, 0, 5.4, 0.2, WROST[1], M.CorrodedMetal)
			Zg.schmuck(false)
		end,
	},
}

-- ---------- Frostfestung ----------
local FSTEIN: Stoff = { c(150, 160, 174), M.Brick, "BD_Quader" }
local FBRUCH: Stoff = { c(122, 130, 144), M.Brick, "BD_Bruchstein" }
local FHOLZ: Stoff = { c(138, 96, 68), M.Wood }
local FBRETT: Stoff = { c(158, 108, 74), M.WoodPlanks, "BD_Kistenholz" }
local FEIS: Stoff = { c(176, 214, 236), M.Ice }
local SCHNEE = c(244, 248, 254)
F.Frostfestung = {
	-- Eisbärenhaus: runde Kuppel aus Schneeblöcken, über dem Giebel schaut ein Eisbär herunter
	eisbaer = {
		wand = { wand = FEIS, sturz = { c(206, 232, 246), M.Ice }, bruestung = FSTEIN },
		bau = function(b)
			local bunt, hell = c(206, 226, 240), c(238, 246, 252)
			sockel(1.3, FSTEIN)
			ecken(1.3, 1.5, 0.45, { SCHNEE, M.Snow })
			band(0.6, 0.55, { SCHNEE, M.Snow })
			K(25.4, 0.8, 19.4, 0, 11.35, 0, SCHNEE, M.Snow)
			for i, q in { { 2.3, 18.6 }, { 2.1, 16.4 }, { 1.7, 12.6 }, { 1.2, 7.4 } } do S(q[1], q[2], 2.4, ({ 12.1, 14.4, 16.5, 18.2 })[i], 0, if i % 2 == 1 then bunt else hell, if i % 2 == 1 then M.Ice else M.Snow) end
			anBlickwand(b)
			K(5.6, 4.6, 3.6, 0, 11.9, -1.3, SCHNEE, M.Snow)
			K(3.2, 2, 1.3, 0, 12.3, 1.1, c(226, 236, 246), M.Snow)
			K(1.2, 0.8, 0.4, 0, 13.6, 1.75, c(44, 52, 70))
			for _, u in SEITEN do
				R(0.9, 1.9, u * 2.2, 16.7, -1.4, SCHNEE, M.Snow)
				B(0.75, u * 1.5, 15.2, 0.5, c(44, 52, 70))
				K(2, 2.3, 1.3, u * 4.4, 10.3, 0.6, c(226, 236, 246), M.Snow)
			end
		end,
	},
	-- Kaminsaal: kleine Burg aus Quadern mit Zinnen, steilem Schneedach und einem mächtigen Schornstein
	kaminsaal = {
		wand = { wand = FSTEIN, bruestung = FBRUCH, sturz = FBRUCH },
		bau = function(b)
			sockel(1.6, FBRUCH)
			ecken(1.6, 1.6, 0.5, { c(190, 198, 210), M.Brick })
			band(0.6, 0.45, FHOLZ)
			K(25.4, 1.2, 19.4, 0, 11.35, 0, FSTEIN[1], M.Brick)
			-- Zinnen: Balken quer durch, die Mitte steckt unter dem Dach
			for _, x in { -10.9, -3.7, 3.7, 10.9 } do K(2.4, 1.7, 19.5, x, 12.5, 0, FSTEIN[1], M.Brick) end
			for _, v in SEITEN do V(22.4, 6.2, 7.8, 0, 12.4, v * 3.9, SCHNEE, M.Snow, if v > 0 then PI else 0) end
			Q(22.8, 0.9, 0, 18.6, 0, FHOLZ[1], M.Wood)
			anBlickwand(b)
			K(6.4, 11.2, 0.95, 0, 0, 0.1, FBRUCH[1], M.Brick)
			K(5.6, 9.4, 3.6, 0, 11.6, -1.4, FBRUCH[1], M.Brick)
			K(6.6, 0.9, 4.6, 0, 21, -1.4, FSTEIN[1], M.Brick)
			K(3.4, 0.8, 1.8, 0, 21.8, -1.4, c(255, 150, 64), M.Neon)
		end,
	},
	-- Schlittenhütte: steiles Holzgiebelhaus quer dazu, gekreuzte Skier in den Giebeln, an der Wand lehnt ein großer Schlitten
	schlitten = {
		wand = { wand = FBRETT, pfosten = FHOLZ, bruestung = FSTEIN },
		bau = function(b)
			local rot, gold = c(190, 62, 58), c(236, 182, 78)
			sockel(1.1, FSTEIN)
			band(0.6, 0.5, FHOLZ)
			K(26.6, 0.5, 20.4, 0, 11.35, 0, FHOLZ[1], M.Wood)
			for _, u in SEITEN do
				V(21.6, 8.6, 13.6, u * 6.8, 11.85, 0, SCHNEE, M.Snow, -u * PI / 2)
				V(22, 7.2, 11.4, u * 5.7, 11.86, 0, FBRETT[1], M.WoodPlanks, -u * PI / 2)
			end
			Q(22.4, 1, 0, 20.5, 0, SCHNEE, M.Snow, PI / 2)
			Zg.schmuck(true)
			for _, v in SEITEN do for _, u in SEITEN do K(0.7, 8.6, 0.2, u * 0.3, 11.9, v * (11.14 + u * 0.12), if u > 0 then rot else gold, nil, nil, nil, -u * 0.72) end end
			Zg.schmuck(false)
			anBlickwand(b)
			for _, u in SEITEN do K(0.5, 9.4, 0.34, u * 2, 1.2, 0.2, gold, M.Metal) end
			for i = 0, 2 do K(5.2, 1.5, 0.3, 0, 3 + i * 2.2, 0.42, rot, M.WoodPlanks) end
		end,
	},
}

return F
