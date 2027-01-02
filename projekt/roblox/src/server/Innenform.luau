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
local fuss = 0 -- Höhe des zuletzt gebauten Sockels: was an der Rückwand steht, steht darauf
local function sockel(h: number, s: Stoff)
	fuss = h
	Zg.schmuck(true)
	for _, v in SEITEN do
		for _, u in SEITEN do K(7.86, h, 0.9, u * 8.57, 0, v * (Z + 0.05), s[1], s[2]) end
		K(0.9, h, 17.16, v * (L + 0.05), 0, 0, s[1], s[2])
	end
	Zg.schmuck(false)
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

-- Dinge an der Rückwand (nach anBlickwand): alles räumlich, vorn bei höchstens 0,58; Walzen stecken halb in der Wand (dicker als 1,5 sähe man sie im Raum)
local function kiste(w: number, h: number, x: number, y: number, f: Color3, m: Enum.Material?, vor: number?, rz: number?): Part
	local v = vor or 0.56
	if y < fuss then h, y = h - fuss + y, fuss end
	return K(w, h, v + 0.2, x, y, (v - 0.2) / 2, f, m, nil, nil, rz)
end
local function rohr(h: number, d: number, x: number, y: number, f: Color3, m: Enum.Material?): Part
	if y < fuss then h, y = h - fuss + y, fuss end
	return S(h, d, x, y, 0.58 - d / 2, f, m)
end
local function quer(l: number, d: number, x: number, y: number, f: Color3, m: Enum.Material?): Part return Q(l, d, x, y, 0.55 - d / 2, f, m) end
-- Balken unter dem Dach, an dem alles hängt
local function leiste(s: Stoff, y: number?) K(17, 0.5, 0.7, 0, y or 9.3, 0.17, s[1], s[2]) end
-- Schlieren und Ruß, nur auf „Hoch“
local function spur(w: number, h: number, x: number, y: number, f: Color3?)
	Zg.fein(true)
	Zg.klar(K(w, h, 0.08, x, y, 0.02, f or c(58, 46, 40)), 0.5)
	Zg.fein(false)
end
-- Lehnender Stab
local function stab(x1: number, x2: number, h: number, d: number, f: Color3, m: Enum.Material?, unten: number?): Part return T(x1, unten or fuss, 0.53 - d / 2, x2, h, 0.48 - d / 2, d, f, m, true) end
local function vordach(w: number, x: number, s: Stoff) V(w, 1.3, 2, x, 9.3, 1, s[1], s[2], PI) end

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
			leiste(KHOLZ)
			Zg.schmuck(false)
			-- Regenrohr mit Fass, daneben lehnen Bambusstangen für die Schirme
			rohr(8.4, 0.7, 5.6, 2.6, c(74, 92, 102), M.Metal)
			rohr(3.4, 1.5, 5.6, 0.6, KBRETT[1], M.Wood)
			for i, x in { -5.8, -4.4, -2.6 } do
				Zg.schmuck(true)
				stab(x, x + 1.3 - i * 0.5, 10.4 - i % 3 * 0.9, 0.56, if i % 2 == 0 then c(176, 168, 92) else c(150, 158, 84), M.Wood)
			end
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
		wand = { blickwand = { c(172, 122, 100), M.Brick, "BD_Backstein" }, wand = WBETON, sturz = WZIEGEL, bruestung = WZIEGEL, stirn = WZIEGEL },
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
			-- Druckleitung: zwei Rohre, ein Querrohr mit Handrad, ein Schaltkasten mit Hebel
			rohr(10.2, 1.3, -5, 1, c(204, 132, 92), M.CorrodedMetal)
			Zg.schmuck(true)
			quer(7.4, 0.8, -1.4, 7.6, c(172, 180, 190), M.Metal)
			rohr(6.6, 0.8, 2.2, 1.1, c(172, 180, 190), M.Metal)
			kiste(2.8, 3.4, 5.4, 3, GELB, M.Metal)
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
		wand = { blickwand = { c(166, 204, 222), M.Brick, "BD_Quader" }, wand = FEIS, sturz = { c(206, 232, 246), M.Ice }, bruestung = FSTEIN },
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
	-- Schlittenhütte: steiles Holzgiebelhaus quer dazu, zwei Skier nebeneinander in den Giebeln, an der Wand lehnt ein großer Schlitten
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
			for _, v in SEITEN do for _, u in SEITEN do K(0.8, 6.4, 0.2, u * 0.9, 12.2, v * 11.14, if u > 0 then rot else gold) end end
			Zg.schmuck(false)
			anBlickwand(b)
			for _, u in SEITEN do K(0.5, 9.4, 0.34, u * 2, 1.2, 0.2, gold, M.Metal) end
			for i = 0, 2 do K(5.2, 1.5, 0.3, 0, 3 + i * 2.2, 0.42, rot, M.WoodPlanks) end
		end,
	},
}

-- ---------- Bausteine für die übrigen Karten ----------
-- Runde Stufen: { Höhe, Durchmesser } von unten nach oben, Farben im Wechsel
local function rund(y: number, stufen: { { number } }, a: Color3, m: Enum.Material, a2: Color3?, m2: Enum.Material?, x: number?, z: number?)
	for i, q in stufen do
		S(q[1] + 0.05, q[2], x or 0, y, z or 0, if i % 2 == 0 and a2 then a2 else a, if i % 2 == 0 and m2 then m2 else m)
		y += q[1]
	end
end
-- Eckige Stufen: { Höhe, Länge, Tiefe }
local function eckig(y: number, stufen: { { number } }, a: Color3, m: Enum.Material, a2: Color3?, m2: Enum.Material?, x: number?, z: number?)
	for i, q in stufen do
		K(q[2], q[1] + 0.05, q[3], x or 0, y, z or 0, if i % 2 == 0 and a2 then a2 else a, if i % 2 == 0 and m2 then m2 else m)
		y += q[1]
	end
end
-- Halbrunder Tunnel aus fünf schrägen Tafeln entlang der langen Seite (eine ganze Walze ragte durch die Decke in den Raum)
local function tunnel(l: number, r: number, y: number, dick: number, f: Color3, m: Enum.Material, klar: number?)
	for i = -2, 2 do
		local w = i * PI / 5
		local p = K(l, dick, 2 * r * math.tan(PI / 10) + dick * 0.3, 0, y + math.cos(w) * r - dick / 2, math.sin(w) * r, f, m, w)
		if klar then Zg.klar(p, klar) end
	end
end
-- Satteldach entlang der langen Seite: Länge, Höhe, Tiefe
local function sattel(l: number, h: number, t: number, y: number, s: Stoff)
	for _, v in SEITEN do V(l, h, t / 2, 0, y, v * t / 4, s[1], s[2], if v > 0 then PI else 0) end
end
local function platte(h: number, vor: number, s: Stoff) K(ID.LANG + vor * 2, h, ID.BREIT + vor * 2, 0, H + 0.35, 0, s[1], s[2]) end
-- Teile im selben Muster links und rechts
local function beide(f: (u: number) -> ()) for _, u in SEITEN do f(u) end end

-- ---------- Neonkreuzung ----------
local NLILA, NNACHT, NCYAN, NPINK, NGELB = c(108, 88, 178), c(62, 56, 100), c(84, 226, 255), c(255, 98, 196), c(255, 206, 84)
F.Neonkreuzung = {
	-- Greifautomat: auf dem Dach steht der gläserne Kasten voller bunter Kugeln, oben hängt die Zange
	greifer = {
		wand = { wand = { c(168, 84, 150), M.Metal, "BD_Blech" }, sturz = { NNACHT, M.Metal }, bruestung = { NNACHT, M.Metal } },
		bau = function(b)
			sockel(1, { NNACHT, M.Metal })
			band(0.5, 0.5, { NPINK, M.Neon })
			platte(1.2, 0.7, { NNACHT, M.Metal })
			for i, p in { { -4.6, -1.6 }, { 0, 1.8 }, { 4.4, -1.4 }, { -2.4, 2.6 }} do B(4.6 + i % 2 * 0.4, p[1], 14.6, p[2], ({ NGELB, NPINK, NCYAN, c(130, 230, 120), c(255, 140, 90) })[i]) end
			Zg.klar(K(15, 7, 11, 0, 12.6, 0, c(196, 226, 255)), 0.72)
			K(16, 1.4, 12, 0, 19.5, 0, c(168, 84, 150), M.Metal)
			S(2.6, 0.7, 0, 17, 0, c(210, 214, 230), M.Metal)
			Zg.fein(true)
			beide(function(u) T(u * 0.4, 17.2, 0, u * 1.8, 15.2, 0, 0.6, c(210, 214, 230), M.Metal) end)
			Zg.fein(false)
			anBlickwand(b)
			-- Klimagerät mit Lüfter, Abluftkanal bis unter das Dach, Stromzähler
			kiste(4.4, 3, 3.4, 2.2, c(196, 200, 214), M.Metal, 0.5)
			R(0.2, 2.3, 2.7, 3.7, 0.49, c(44, 42, 60), M.Metal)
			kiste(2.2, 6.6, -3.6, 4.6, c(150, 156, 176), M.Metal)
			kiste(3, 2.4, -3.6, 2.4, c(120, 126, 148), M.Metal, 0.5)
			Zg.schmuck(true)
			rohr(6, 0.5, 4.6, 5.2, NNACHT, M.Metal)
			Zg.schmuck(false)
			spur(1.6, 1.9, 3.8, 1)
		end,
	},
	-- Rechenkern: ein Turm aus gestapelten Schränken, dazwischen Leuchtfugen, obenauf die Säule
	rechenkern = {
		wand = { wand = { c(92, 84, 152), M.Metal, "BD_Platten" }, pfosten = { NLILA, M.Metal }, bruestung = { NLILA, M.Metal } },
		bau = function(b)
			sockel(0.8, { NLILA, M.Metal })
			ecken(0.8, 0.6, 0.3, { NCYAN, M.Neon })
			platte(0.9, 0.6, { NLILA, M.Metal })
			eckig(12.2, { { 2.4, 19, 14 }, { 0.5, 18, 13 }, { 2.4, 14, 11 }, { 0.5, 13, 10 }, { 2, 9, 8 } }, NNACHT, M.Metal, NCYAN, M.Neon)
			S(4.6, 2, 0, 20, 0, NCYAN, M.Neon)
			S(0.7, 4, 0, 24.2, 0, NLILA, M.Metal)
			anBlickwand(b)
			-- dicke Kabelbündel laufen vom Dach in den Verteilerkasten
			kiste(5.4, 3.8, 0, 1, NNACHT, M.Metal)
			for i = -1, 1 do rohr(6.6, 0.8, i * 1.5, 4.7, ({ c(196, 92, 160), c(52, 48, 72), c(74, 156, 184) })[i + 2]) end
			rohr(8.6, 0.7, 5.4, 0.8, NLILA, M.Metal)
			K(3.4, 0.35, 0.2, 0, 3.6, 0.5, NCYAN, M.Neon)
		end,
	},
}

-- ---------- Tempelhof ----------
local TSTEIN: Stoff = { c(204, 188, 150), M.Limestone }
local TZIEGEL: Stoff = { c(196, 122, 84), M.Brick, "BD_Quader" }
local TBLAU, TMESSING = c(66, 108, 150), c(214, 164, 82)
F.Tempelhof = {
	-- Töpferei: das Dach ist ein bauchiger Flaschenofen aus Ziegeln mit glühendem Rand
	toepferei = {
		wand = { blickwand = { c(214, 200, 166), M.Brick, "BD_Quader" }, wand = TZIEGEL, sturz = TSTEIN, bruestung = TSTEIN },
		bau = function(b)
			sockel(1.3, TSTEIN)
			ecken(1.3, 1.5, 0.42, TSTEIN)
			platte(0.8, 0.6, TSTEIN)
			rund(12, { { 2.6, 16.8 }, { 2.6, 14.8 }, { 2.4, 11.4 }, { 2.1, 7.6 }, { 2.6, 5 } }, TZIEGEL[1], M.Brick, c(176, 104, 70), M.Brick)
			S(0.9, 6, 0, 24.1, 0, TSTEIN[1], TSTEIN[2])
			S(0.5, 3.6, 0, 24.7, 0, c(255, 146, 50), M.Neon)
			anBlickwand(b)
			-- zwei Borde voller Töpfe und Krüge, darunter gestapelte Ziegel
			Zg.schmuck(true)
			for i = 0, 1 do kiste(11, 0.4, 0, 3.6 + i * 3.2, KHOLZ[1], M.Wood) end
			for i, x in { -3.8, 0.6, 3.9 } do rohr(({ 2.1, 1.5, 2.3 })[i], 1.5, x, 4, ({ TZIEGEL[1], TBLAU, c(222, 196, 150) })[i]) end
			Zg.fein(true)
			rohr(2.3, 1.4, -1.8, 7.2, c(222, 196, 150))
			rohr(1.7, 1.5, 2.6, 7.2, TZIEGEL[1])
			Zg.fein(false)
			kiste(4.6, 1.9, -2.6, 1.3, c(176, 104, 70), M.Brick)
			Zg.schmuck(false)
		end,
	},
	-- Sternkunde: ein runder Turm trägt eine blaue Kuppel mit offenem Spalt, ein Fernrohr schaut heraus
	sternkunde = {
		wand = { blickwand = { c(206, 192, 158), M.Brick, "BD_Quader" }, wand = { c(222, 208, 174), M.Limestone }, pfosten = { TBLAU, M.Limestone }, bruestung = { c(150, 168, 178), M.Limestone } },
		bau = function(b)
			sockel(0.9, { c(150, 168, 178), M.Limestone })
			band(0.7, 0.5, { TMESSING, M.Metal })
			platte(1, 0.6, { c(222, 208, 174), M.Limestone })
			S(5.4, 13.2, -4.4, 12.2, 0, c(222, 208, 174), M.Limestone)
			S(0.7, 14, -4.4, 17.3, 0, TMESSING, M.Metal)
			B(12, -4.4, 17.8, 0, TBLAU, M.Metal)
			Q(2.6, 12.2, -4.4, 17.8, 0, c(40, 50, 78))
			T(-4.4, 19.4, 0, -4.4, 25.4, 8, 2.2, TMESSING, M.Metal, true)
			T(-4.4, 24.9, 7.4, -4.4, 26, 8.9, 2.8, c(222, 208, 174), M.Metal, true)
			anBlickwand(b)
			-- eine Leiter führt hinauf zum Fernrohr, daneben ein Fallrohr aus Messing und ein Steintrog mit Grün
			beide(function(u) T(u * 1.3 - 1.6, fuss, 0.4, u * 1.1 - 1.6, 11.2, 0.36, 0.34, KHOLZ[1], M.Wood) end)
			for i = 0, 3 do
				Zg.fein(i % 2 == 1)
				quer(2.3, 0.34, -1.6, 2.2 + i * 2.3, KHOLZ[1], M.Wood)
			end
			Zg.fein(false)
			Zg.fein(true)
			rohr(10.4, 0.8, 5.8, 0.9, TMESSING, M.Metal)
			Zg.fein(false)
		end,
	},
}

-- ---------- Mondbasis ----------
local MWEISS: Stoff = { c(222, 230, 240), M.Metal, "BD_Blech" }
local MGRAU: Stoff = { c(128, 138, 156), M.Metal, "BD_Maschine" }
local MORANGE = c(240, 140, 62)
F.Mondbasis = {
	-- Labor: ein Gewächshaus als gläserne Tonne, darin wachsen Mondpflanzen
	labor = {
		wand = { wand = MWEISS, bruestung = { c(116, 190, 146), M.Metal } },
		bau = function(b)
			sockel(0.8, MGRAU)
			platte(1, 0.6, MWEISS)
			for i, x in { -7.4, -0.2, 7.2 } do B(({ 5.4, 6.8, 5 })[i], x, ({ 14.8, 15.5, 14.6 })[i], 0, ({ c(86, 176, 98), c(120, 200, 110), c(214, 110, 150) })[i], M.SmoothPlastic) end
			tunnel(23, 8.4, 11.9, 0.5, c(176, 240, 220), M.SmoothPlastic, 0.6)
			beide(function(u) K(0.8, 1.6, 17.4, u * 11.4, 12.2, 0, MWEISS[1], M.Metal) end)
			anBlickwand(b)
			-- drei Tanks mit Nährlösung, oben und unten durch Rohre verbunden
			for i = -1, 1 do rohr(6.2, 1.5, i * 3.4, 1.6, ({ c(116, 190, 146), MWEISS[1], c(116, 190, 146) })[i + 2], M.Metal) end
			Zg.schmuck(true)
			kiste(10, 0.8, 0, 0.9, MGRAU[1], M.Metal, 0.58)
			Zg.fein(true)
			quer(9.6, 0.7, 0, 8.6, MGRAU[1], M.Metal)
			Zg.fein(false)
			Zg.schmuck(false)
		end,
	},
	-- Garage: schräges Dach, darauf zwei große Sonnensegel an einem Mast, hinten ein Reifen, so hoch wie die Wand
	mondauto = {
		wand = { blickwand = MGRAU, wand = { c(150, 160, 180), M.Metal, "BD_Blech" }, sturz = { MORANGE, M.Metal, "BD_Blech" }, bruestung = MWEISS },
		bau = function(b)
			sockel(1.4, { c(84, 92, 110), M.Metal })
			ecken(1.4, 1.4, 0.4, { MORANGE, M.Metal })
			platte(0.6, 0.7, { c(84, 92, 110), M.Metal })
			V(24.6, 4.4, 18.6, 0, 11.9, 0, MWEISS[1], M.Metal)
			S(7, 1.2, 0, 14, 2, c(84, 92, 110), M.Metal)
			beide(function(u)
				K(10.4, 0.5, 8, u * 6.6, 20.4, 2, c(52, 86, 160), M.Metal, -0.5)
			end)
			Q(4, 0.9, 0, 20.6, 2, MORANGE, M.Metal)
			anBlickwand(b)
			-- drei Sauerstoffflaschen, ein Ersatzrad lehnt daneben
			for i = 0, 2 do
				Zg.schmuck(i > 0)
				rohr(5.4, 1.3, -5.6 + i * 1.7, 1.4, if i == 1 then MORANGE else MWEISS[1], M.Metal)
			end
			Zg.schmuck(false)
			R(0.56, 4.4, 3, 3.6, 0.3, c(64, 70, 86))
			R(0.2, 2.3, 3, 3.6, 0.5, c(150, 156, 170), M.DiamondPlate)
		end,
	},
}

-- ---------- Gletscher ----------
local GHOLZ: Stoff = { c(148, 104, 72), M.WoodPlanks, "BD_Bretter" }
local GDUNKEL: Stoff = { c(112, 78, 56), M.Wood }
local GSCHNEE = c(244, 248, 254)
local KACHEL = c(70, 142, 156)
F.Gletscher = {
	-- Mammuthaus: ein spitzes Zelt aus braunem Fell, an beiden Giebeln biegen sich riesige Stoßzähne nach oben
	mammut = {
		wand = { wand = GHOLZ, pfosten = GDUNKEL, bruestung = { c(168, 216, 240), M.Ice, "BD_Eis" } },
		bau = function(b)
			local fell, zahn = c(150, 100, 70), c(248, 238, 214)
			sockel(1.1, { c(168, 216, 240), M.Ice })
			platte(0.7, 0.9, GDUNKEL)
			sattel(23, 11, 19.6, 12, { fell, M.Leather })
			sattel(24.4, 3.4, 6.2, 19.9, { GSCHNEE, M.Snow })
			beide(function(u)
				beide(function(v)
					T(u * 12.6, 11.4, v * 8, u * 14.6, 14.6, v * 9.6, 1.5, zahn, nil, true)
					T(u * 14.6, 14.2, v * 9.6, u * 14.2, 19.4, v * 7, 1.1, zahn, nil, true)
				end)
			end)
			anBlickwand(b)
			-- ein Stapel Brennholz unter einer Schneehaube
			for i, p in { { -0.3, 2.2 }, { 0.3, 3.6 }, { -0.1, 5 } } do quer(9.4 - i * 0.5, 1.45, p[1], p[2], if i % 2 == 0 then c(214, 168, 118) else c(184, 134, 92), M.Wood) end
			Zg.fein(true)
			beide(function(u) kiste(0.6, 5.7, u * 5.1, 0.6, GDUNKEL[1], M.Wood, 0.58) end)
			Zg.fein(false)
			Zg.schmuck(true)
			kiste(9.4, 0.7, 0, 5.7, GSCHNEE, M.Snow, 0.52)
			Zg.schmuck(false)
		end,
	},
	-- Ofenstube: Kachelwände, dickes Schneedach mit Knick und ein grüner Kachelofen als Schornstein
	ofenstube = {
		wand = { wand = { c(196, 88, 72), M.WoodPlanks, "BD_Bretter" }, sturz = { c(236, 240, 244), M.Wood }, pfosten = { c(236, 240, 244), M.Wood } },
		bau = function(b)
			sockel(1.5, { KACHEL, M.SmoothPlastic })
			ecken(1.5, 1.2, 0.36, { c(236, 240, 244), M.Wood })
			platte(0.6, 1, GDUNKEL)
			beide(function(v) V(25.4, 4.6, 4, 0, 11.9, v * 7.9, GSCHNEE, M.Snow, if v > 0 then PI else 0) end)
			K(25.4, 4.6, 11.9, 0, 11.9, 0, GSCHNEE, M.Snow)
			K(6, 5.4, 6, -5, 16.3, 0, KACHEL)
			K(7, 0.8, 7, -5, 21.5, 0, c(236, 206, 130))
			K(4, 2.4, 4, -5, 22.2, 0, KACHEL)
			Zg.fein(true)
			S(1.4, 1.8, -5, 24.5, 0, c(90, 96, 106), M.Metal)
			Zg.fein(false)
			anBlickwand(b)
			-- Ofenrohr bis über den Dachrand, Kohlenkiste und Schneeschaufel
			rohr(8.8, 1.4, -4.8, 1.5, c(150, 158, 170), M.Metal)
			Zg.schmuck(true)
			kiste(4.6, 2.9, 0, 1, c(176, 132, 92), M.WoodPlanks)
			stab(4.3, 5, 7.6, 0.4, KHOLZ[1], M.Wood)
			kiste(1.9, 2.1, 4.2, 0.6, c(150, 160, 172), M.Metal, 0.52, -0.1)
			Zg.schmuck(false)
		end,
	},
}

-- ---------- Wüstenfort ----------
local WLEHM: Stoff = { c(222, 176, 122), M.Sandstone }
local WHELL: Stoff = { c(240, 210, 164), M.Sandstone }
local WHOLZ: Stoff = { c(124, 80, 52), M.Wood, "BD_Balken" }
local WTUERKIS, WROT, WOCKER = c(46, 150, 156), c(196, 74, 58), c(236, 178, 80)
F["Wüstenfort"] = {
	-- Weberei: über der Dachterrasse spannt sich ein gestreiftes Tuch, hinten hängt ein Teppich
	webstuhl = {
		wand = { blickwand = { c(226, 190, 140), M.Brick, "BD_Bruchstein" }, wand = WHELL, pfosten = WHOLZ, bruestung = { WROT, M.Sandstone } },
		bau = function(b)
			sockel(0.9, WLEHM)
			band(0.6, 0.5, WHOLZ)
			platte(1.3, 0.5, WLEHM)
			beide(function(u) for _, v in SEITEN do T(u * 11.2, 12, v * 8, u * 11.2, if v > 0 then 20 else 15.6, v * 8, 0.8, WHOLZ[1], M.Wood) end end)
			for i = 0, 5 do K(4.4, 0.4, 18.4, -11 + i * 4.4, 17.6, 0, ({ WROT, WHELL[1], WTUERKIS })[i % 3 + 1], M.Leather, -0.268) end
			anBlickwand(b)
			-- gefärbte Tücher trocknen auf einer Stange, daneben ein Färbebottich
			quer(13, 0.5, 0, 8.6, WHOLZ[1], M.Wood)
			for i, q in { { -4.4, 5.4, WROT }, { -0.9, 4.4, WOCKER }, { 2.4, 5.8, WTUERKIS } } do K(2.9, q[2] :: number, 0.24, q[1] :: number, 8.5 - (q[2] :: number), 0.4 - i % 2 * 0.06, q[3] :: Color3, M.Leather, 0.03, nil, i * 0.03 - 0.06) end
		end,
	},
	-- Brunnenhaus: ein hoher Windturm mit Luftschlitzen kühlt das Wasser darunter
	brunnen = {
		wand = { blickwand = { c(210, 164, 112), M.Brick, "BD_Bruchstein" }, wand = WLEHM, sturz = { WTUERKIS, M.Sandstone }, bruestung = { WTUERKIS, M.Sandstone } },
		bau = function(b)
			sockel(1.6, WHELL)
			ecken(1.6, 1.4, 0.5, WHELL)
			platte(1, 0.7, WHELL)
			K(10, 9.6, 8, 0, 12.2, 0, WLEHM[1], WLEHM[2])
			for i = -1, 1 do K(1.6, 6, 8.5, i * 2.9, 14, 0, c(92, 66, 52)) end
			K(10.7, 0.8, 8.8, 0, 16.4, 0, WHELL[1], WHELL[2])
			K(11.4, 1.2, 9.4, 0, 21.4, 0, WTUERKIS)
			anBlickwand(b)
			-- Tonrohr mit Auslauf über einem steinernen Trog, zwei Wasserkrüge
			rohr(7.4, 0.9, -1.4, 3.9, c(186, 112, 74))
			kiste(6.4, 1.9, -1.4, 0.9, WHELL[1], WHELL[2], 0.58)
			Zg.fein(true)
			rohr(3, 1.5, 4.2, 0.6, c(196, 122, 80))
			kiste(5.6, 0.2, -1.4, 2.76, c(110, 196, 210), nil, 0.5)
			rohr(2.2, 1.4, 6, 0.6, c(214, 160, 110))
			Zg.fein(false)
		end,
	},
}

-- ---------- Lavagrube (alte Gießerei) ----------
local LZIEGEL: Stoff = { c(184, 142, 110), M.Brick, "BD_Ziegel" }
local LBLECH: Stoff = { c(140, 124, 106), M.CorrodedMetal, "BD_BlechAlt" }
local LTRAEGER: Stoff = { c(118, 104, 92), M.CorrodedMetal, "BD_Traeger" }
local LROST: Stoff = { c(152, 98, 74), M.CorrodedMetal, "BD_Rostplatte" }
local LGLUT = c(255, 132, 44)
F.Lavagrube = {
	-- Schmiede: das Dach zieht sich als Rauchfang zu einem dicken Schlot zusammen, hinten ein Amboss
	schmiede = {
		wand = { wand = LZIEGEL, sturz = LTRAEGER, bruestung = LZIEGEL },
		bau = function(b)
			sockel(1.4, { c(134, 122, 110), M.Concrete })
			ecken(1.4, 1.4, 0.42, LTRAEGER)
			platte(0.8, 0.7, LTRAEGER)
			eckig(12, { { 1.9, 22.4, 16.6 }, { 1.9, 17.6, 13.2 }, { 1.9, 12.8, 9.8 }, { 1.6, 8.4, 6.6 } }, LBLECH[1], M.CorrodedMetal, LROST[1], M.CorrodedMetal)
			K(5, 6, 4.4, 0, 19.2, 0, LZIEGEL[1], M.Brick)
			K(6, 0.9, 5.4, 0, 25, 0, LTRAEGER[1], M.CorrodedMetal)
			K(3.4, 0.6, 2.8, 0, 25.7, 0, LGLUT, M.Neon)
			anBlickwand(b)
			-- Werkzeughalter: an der Schiene hängen Hammer, Zange und Schürhaken
			Zg.schmuck(true)
			kiste(12, 0.7, 0, 8.4, LTRAEGER[1], M.CorrodedMetal, 0.36)
			Zg.schmuck(false)
			for i, q in { { -4, 5 }, { 0, 5.8 }, { 4, 4.6 } } do kiste(0.5, q[2], q[1], 8.6 - q[2], if i == 2 then c(176, 170, 168) else c(188, 138, 92), if i == 2 then M.Metal else M.Wood, 0.54) end
			kiste(2.6, 1.3, -4, 3, c(176, 170, 168), M.Metal, 0.58)
			Zg.fein(true)
			kiste(1.9, 1.7, 4, 3, c(176, 170, 168), M.Metal, 0.58)
			Zg.fein(false)
		end,
	},
	-- Glutkern: das Dach ist ein flaches Gießbecken voller Schmelze, genau unter dem Tiegel der Karte; zwei Rinnen führen hinaus
	glutkern = {
		wand = { blickwand = LZIEGEL, wand = LBLECH, pfosten = LROST, bruestung = LZIEGEL },
		bau = function(b)
			sockel(1, LROST)
			band(0.7, 0.52, LROST)
			platte(1.2, 0.5, LTRAEGER)
			S(1.6, 15.8, 0, 12.4, 0, c(196, 178, 154), M.Concrete)
			S(0.8, 16.6, 0, 15.6, 0, c(214, 196, 170), M.Concrete)
			S(3.7, 15.2, 0, 12.35, 0, LGLUT, M.Neon)
			-- über den Beckenrand läuft vorn und hinten Schmelze
			for _, v in SEITEN do
				K(2.9, 4.5, 0.5, 0, 12, v * 8.5, LGLUT, M.Neon)
				K(1.8, 2.7, 1.3, -0.4, 9.4, v * 9.25, LGLUT, M.Neon)
			end
			beide(function(u)
				K(6.4, 2, 4.4, u * 10, 12.4, 0, LTRAEGER[1], M.CorrodedMetal)
			end)
			anBlickwand(b)
			-- gegossene Barren kühlen auf einem Gestell ab, der oberste glüht noch; Rauchrohr mit Rost
			for i = 0, 2 do kiste(6.4 - i * 1.1, 1.1, 1.8, 1.4 + i * 1.3, if i == 2 then LGLUT else c(186, 170, 158), if i == 2 then M.Neon else M.Metal, 0.56 - i * 0.03) end
			Zg.schmuck(true)
			rohr(9.8, 1.5, -5, 1.1, LROST[1], M.CorrodedMetal)
			Zg.schmuck(false)
		end,
	},
}

-- ---------- Dachgarten ----------
local DZIEGEL: Stoff = { c(214, 150, 118), M.Brick, "BD_Backstein" }
local DHOLZ: Stoff = { c(178, 126, 82), M.WoodPlanks, "BD_Kistenholz" }
local DGRUEN, DTOPF = c(98, 164, 88), c(206, 116, 82)
F.Dachgarten = {
	-- Blumenhaus: ein Blumentopf so breit wie das Dach, daraus wächst die Riesenblume
	riesenblume = {
		wand = { wand = { c(132, 180, 116), M.WoodPlanks, "BD_Kistenholz" }, pfosten = { c(240, 236, 226), M.Wood }, sturz = { c(240, 236, 226), M.Wood } },
		bau = function(b)
			sockel(1.1, DZIEGEL)
			platte(0.8, 0.8, { c(240, 236, 226), M.Wood })
			rund(12.1, { { 2.4, 11.4 }, { 2.4, 13.2 }, { 1.3, 15.2 } }, DTOPF, M.SmoothPlastic)
			S(0.6, 13.8, 0, 17.9, 0, DGRUEN, M.Grass)
			S(4.6, 1.2, 0, 18, 0, c(78, 146, 78))
			for i = 0, 3 do K(8.6, 2.2, 0.7, 0, 22.5, 0, if i % 2 == 0 then c(255, 204, 60) else c(250, 176, 46), nil, nil, nil, i * PI / 4) end
			R(1.6, 4.4, 0, 23.6, 0, c(120, 76, 48))
			beide(function(u) K(4, 1.4, 1.6, u * 2.2, 19.4, 0, DGRUEN, nil, nil, nil, u * 0.5) end)
			anBlickwand(b)
			-- Rankgitter aus Latten über einem Pflanzkasten, Efeu klettert daran hoch
			for i = -1.5, 1.5 do
				Zg.schmuck(math.abs(i) < 1)
				kiste(0.36, 7, i * 2.5, 2, c(240, 236, 226), M.Wood, 0.34)
			end
			Zg.schmuck(false)
			kiste(10.4, 1.8, 0, 0.7, DZIEGEL[1], M.Brick, 0.58)
			for i, p in { { -4.2, -3.2, 7.4 }, { 1.4, 3.3, 8.2 } } do T(p[1], 2, 0.1, p[2], p[3], 0.1, 0.6, DGRUEN, M.LeafyGrass, true) end
			for i = -1, 1 do
				Zg.fein(i == 0)
				B(1.5, i * 3.4 - 0.4, 2.9, -0.18, if i == 0 then c(120, 176, 92) else DGRUEN, M.LeafyGrass)
			end
			Zg.fein(false)
		end,
	},
	-- Imkerei: das Dach ist ein goldener Bienenkorb mit Flugloch, hinten Waben
	imkerei = {
		wand = { wand = DHOLZ, bruestung = { c(250, 200, 92), M.WoodPlanks }, sturz = { c(250, 200, 92), M.WoodPlanks } },
		bau = function(b)
			sockel(0.8, { c(172, 166, 158), M.Concrete })
			ecken(0.8, 1.2, 0.36, { c(120, 84, 58), M.Wood })
			platte(0.6, 0.9, { c(120, 84, 58), M.Wood })
			rund(11.9, { { 2, 17.6 }, { 2.1, 18.6 }, { 2.1, 17.8 }, { 2, 15.4 }, { 1.8, 11.6 }, { 1.4, 6.6 } }, c(250, 200, 92), M.SmoothPlastic, c(232, 168, 60), M.SmoothPlastic)
			B(1.8, 0, 23.8, 0, c(120, 84, 58))
			Q(18.6, 3, 0, 15, 0, c(84, 54, 40), M.Wood, PI / 2)
			anBlickwand(b)
			-- drei Bienenkästen auf einem Bord, darüber ein Wellblech
			kiste(12.4, 0.5, 0, 2.2, c(206, 160, 108), M.Wood, 0.58)
			for i = -1, 1 do
				kiste(2.7, 2.7, i * 3.8, 2.7, ({ c(238, 232, 214), c(196, 160, 84), c(126, 164, 178) })[i + 2], M.WoodPlanks, 0.5)
			end
			kiste(11.6, 0.4, 0, 5.4, c(160, 164, 168), M.Metal, 0.58)
		end,
	},
}

-- ---------- Containerhafen ----------
local CBLAU: Stoff = { c(84, 142, 172), M.WoodPlanks, "BD_Kistenholz" }
local CWEISS: Stoff = { c(236, 234, 226), M.Metal }
local CROT = c(200, 82, 64)
F.Containerhafen = {
	-- Fischhalle: ein umgedrehtes Boot mit dem Kiel nach oben ist das Dach
	fischhalle = {
		wand = { wand = CBLAU, pfosten = { c(236, 232, 220), M.WoodPlanks }, bruestung = { c(236, 232, 220), M.WoodPlanks } },
		bau = function(b)
			sockel(1.2, { c(150, 146, 138), M.Concrete })
			band(0.6, 0.5, { CROT, M.WoodPlanks })
			K(24, 0.6, 19.6, 0, 11.35, 0, c(236, 232, 220), M.WoodPlanks)
			beide(function(v) V(20, 3.2, 4.2, 0, 11.9, v * 7.6, CROT, M.WoodPlanks, if v > 0 then PI else 0) end)
			K(20, 3.2, 11.1, 0, 11.9, 0, CROT, M.WoodPlanks)
			sattel(20, 3, 11, 15.05, { c(236, 232, 220), M.WoodPlanks })
			beide(function(u) V(11, 3.2, 5, u * 12.5, 11.9, 0, CROT, M.WoodPlanks, -u * PI / 2) end)
			K(3, 5.6, 0.8, -12.6, 14.6, 0, c(120, 84, 60), M.Wood) -- Ruderblatt
			K(26, 0.8, 1, 0, 17.8, 0, c(120, 84, 60), M.Wood)
			anBlickwand(b)
			-- an der Stange hängt ein in Falten gelegtes Fischernetz mit Schwimmern, ein Ruder lehnt daneben
			quer(11, 0.5, -1.6, 8.7, c(120, 84, 60), M.Wood)
			for i, h in { 5.6, 4.6, 5.2 } do rohr(h, 1.5, -5.4 + i * 1.35, 8.7 - h, if i == 2 then c(66, 106, 96) else c(84, 130, 114), M.Leather) end
			for i = 0, 1 do rohr(0.9, 1.1, -4.05 + i * 2.7, 2.3 + i * 0.4, if i == 1 then c(236, 232, 220) else c(224, 130, 66)) end
			Zg.schmuck(true)
			stab(6.4, 5.2, 9.6, 0.42, c(168, 126, 86), M.Wood)
			Zg.schmuck(false)
		end,
	},
	-- Schraubenwerft: weiße Schiffsbrücke mit Fensterband, dahinter ein roter Schornstein
	schraube = {
		wand = { wand = { c(130, 104, 92), M.CorrodedMetal, "BD_Rippenblech" }, sturz = CWEISS, bruestung = { c(66, 104, 140), M.Metal } },
		bau = function(b)
			sockel(0.9, { c(66, 104, 140), M.Metal })
			ecken(0.9, 1.3, 0.4, CWEISS)
			platte(0.9, 0.8, CWEISS)
			K(17, 3, 14, -2, 12.2, 0, CWEISS[1], M.Metal)
			K(13, 3.4, 11, -3, 15.1, 0, CWEISS[1], M.Metal)
			K(13.5, 1.6, 11.5, -3, 16, 0, c(60, 92, 120))
			K(14.4, 0.6, 12.4, -3, 18.4, 0, c(66, 104, 140), M.Metal)
			S(9, 4.4, 8.4, 12.2, 0, CROT, M.Metal)
			S(1.6, 4.7, 8.4, 17.6, 0, CWEISS[1], M.Metal)
			anBlickwand(b)
			-- Taufender hängen an einem Rohr, daneben Schlauch und Steigleitung
			quer(10.8, 0.6, -1.4, 8.4, CWEISS[1], M.Metal)
			Zg.schmuck(true)
			for i = 0, 1 do rohr(3.6 - i * 0.5, 1.45, i * 3.4 - 4, 3 + i * 0.9, c(176, 142, 98), M.Leather) end
			Zg.schmuck(false)
			rohr(9.8, 0.9, 5.7, 1, CROT, M.Metal)
		end,
	},
}

-- ---------- Kristallhöhle ----------
local HHOLZ: Stoff = { c(164, 120, 88), M.WoodPlanks, "BD_Kistenholz" }
local HBALKEN: Stoff = { c(118, 84, 62), M.Wood, "BD_Balken" }
local HFELS: Stoff = { c(116, 100, 138), M.Rock, "BD_Mond" }
local HVIO, HTUE, HROSA = c(190, 116, 255), c(96, 226, 236), c(255, 128, 214)
F["Kristallhöhle"] = {
	-- Grubenhaus: über dem flachen Giebel steht der Förderturm mit seinem großen Rad
	lore = {
		wand = { blickwand = { c(128, 110, 148), M.Rock, "BD_Mond" }, wand = HHOLZ, pfosten = HBALKEN, bruestung = HBALKEN },
		bau = function(b)
			sockel(1.3, { c(132, 114, 150), M.Slate })
			band(0.8, 0.5, HBALKEN)
			platte(0.6, 0.9, HBALKEN)
			sattel(25, 3.6, 19.6, 11.9, { c(126, 92, 70), M.WoodPlanks })
			beide(function(v)
				T(-3.4, 12.6, v * 4.6, 0, 24, v * 1.8, 1, HBALKEN[1], M.Wood)
				T(4.6, 12.6, v * 4.6, 0.4, 24, v * 1.8, 1, HBALKEN[1], M.Wood)
			end)
			K(3.4, 0.9, 5.6, 0.2, 23.4, 0, HBALKEN[1], M.Wood)
			R(0.8, 6.4, 0.2, 22.6, 0, c(214, 146, 70), M.Metal)
			R(1, 4.6, 0.2, 22.6, 0, c(94, 100, 122), M.Metal)
			anBlickwand(b)
			-- Stützbalken für den Stollen lehnen an der Wand, daneben Kiste und Grubenlampe
			for i, x in { -6, -4.6, -3 } do kiste(1.1, 8.6 - i % 2 * 1.1, x, 0.6, if i == 2 then HHOLZ[1] else HBALKEN[1], M.Wood, 0.58, 0.05 - i * 0.05) end
			Zg.schmuck(true)
			kiste(4.2, 2.6, 2.6, 1, c(120, 98, 84), M.WoodPlanks)
			Zg.schmuck(false)
			rohr(1.3, 0.9, 5.6, 6.6, c(255, 206, 120), M.Neon)
			Zg.fein(true)
			kiste(1.3, 0.5, 5.6, 7.9, c(94, 100, 122), M.Metal, 0.58)
			Zg.fein(false)
		end,
	},
	-- Drusenhaus: ein Haufen aus Fels liegt auf dem Dach, mächtige Kristalle brechen heraus
	druse = {
		wand = { wand = HFELS, sturz = { c(96, 82, 118), M.Rock }, bruestung = { c(96, 82, 118), M.Rock } },
		bau = function(b)
			sockel(1.8, { c(96, 82, 118), M.Rock })
			platte(1, 0.6, { c(96, 82, 118), M.Rock })
			K(22, 3.6, 16, 0, 12, 0, HFELS[1], M.Rock, nil, 0.06)
			K(15, 3.4, 12, -1.6, 15, 0.4, c(96, 82, 118), M.Rock, nil, -0.2)
			for i, k in { { -1, 0, 9, 2.6, 0.05 }, { 4.4, 2.6, 7, 2, -0.45 }, { -6.4, -2, 7, 2.2, 0.5 }, { 7.6, -3.6, 5, 1.6, -0.6 }, { -3, 4.4, 5, 1.6, 0.25 } } do
				K(k[4], k[3], k[4], k[1], 16.4 - math.abs(k[1]) * 0.3, k[2], ({ HVIO, HROSA, HTUE })[i % 3 + 1], M.Neon, (if k[2] > 0 then 0.3 else -0.2), 0.4, k[5])
			end
			anBlickwand(b)
			-- aus dem Fels der Wand brechen Kristalle
			Zg.schmuck(true)
			K(6.4, 3.4, 0.7, -2.6, 1.4, 0.15, c(96, 82, 118), M.Rock, nil, nil, 0.14)
			K(4.6, 2.6, 0.7, 3.4, 4.9, 0.12, c(128, 112, 150), M.Rock, nil, nil, -0.3)
			Zg.schmuck(false)
			for i, k in { { -3.6, 3.4, 3.9, 1.3, 0.2, HVIO }, { -1.6, 3.2, 3.2, 1.1, -0.45, HTUE }, { 3, 6.4, 3.4, 1.1, 0.3, HROSA } } do
				K(k[4] :: number, k[3] :: number, 0.8, k[1] :: number, k[2] :: number, 0.1, k[6] :: Color3, M.Neon, nil, nil, k[5] :: number)
			end
		end,
	},
}

-- ---------- Turmarena ----------
local RBETON: Stoff = { c(206, 202, 196), M.Concrete, "BD_Beton" }
local RZIEGEL: Stoff = { c(180, 122, 98), M.Brick, "BD_Backstein" }
local RSTAHL: Stoff = { c(98, 108, 134), M.Metal }
local RORANGE, RGELB = c(238, 148, 66), c(246, 194, 74)
F.Turmarena = {
	-- Uhrenhaus: ein Uhrturm mit Zifferblättern ohne Ziffern und spitzem Helm
	uhrwerk = {
		wand = { blickwand = { c(180, 122, 98), M.Brick, "BD_Backstein" }, wand = RZIEGEL, sturz = RBETON, pfosten = RBETON },
		bau = function(b)
			sockel(1.3, RBETON)
			band(0.7, 0.5, RSTAHL)
			platte(0.9, 0.7, RSTAHL)
			K(10, 8.4, 9, 0, 12.2, 0, RZIEGEL[1], M.Brick)
			K(11, 0.9, 10, 0, 20.4, 0, RBETON[1], M.Concrete)
			eckig(21.2, { { 1.7, 9.4, 8.6 }, { 1.7, 6.2, 5.8 }, { 1.7, 3, 3 } }, RSTAHL[1], M.Metal)
			R(9.6, 6.6, 0, 16.4, 0, RGELB, M.Metal)
			R(9.9, 5.8, 0, 16.4, 0, c(250, 244, 226))
			K(0.6, 2.6, 10.2, 0, 16.3, 0, c(44, 46, 58))
			K(2.2, 0.6, 10.3, 0.8, 16.1, 0, c(44, 46, 58))
			anBlickwand(b)
			-- die Gewichte der Turmuhr hängen an zwei Seilen herab
			Zg.schmuck(true)
			kiste(6.4, 1.1, 0, 9.6, RSTAHL[1], M.Metal, 0.58)
			beide(function(u)
				rohr(4.4 - u * 1.2, 0.3, u * 1.8, 5.4 + u * 1.2, c(60, 62, 72), M.Metal)
				rohr(3.2, 1.4, u * 1.8, 2.4 + u * 1.2, RORANGE, M.Metal)
			end)
			Zg.schmuck(false)
		end,
	},
	-- Windhaus: auf dem Dach ein mannshoher Lüfter und ein Windrad mit drei Flügeln
	windrad = {
		wand = { blickwand = { c(206, 210, 216), M.CorrodedMetal, "BD_BlechAlt" }, wand = { c(222, 226, 230), M.Metal }, bruestung = { c(92, 148, 180), M.Metal }, pfosten = { c(92, 148, 180), M.Metal } },
		bau = function(b)
			sockel(1, { c(92, 148, 180), M.Metal })
			platte(0.7, 0.6, RSTAHL)
			-- links der Lüfterkasten, man schaut von beiden Seiten hinein
			K(10, 9, 10, -6, 12.2, 0, c(92, 148, 180), M.Metal)
			for i, d in { 8.2, 7, 2.2 } do R(10.2 + i * 0.2, d, -6, 16.7, 0, ({ c(222, 226, 230), c(44, 50, 66), RORANGE })[i], M.Metal) end
			S(8, 1.5, 6.6, 12.2, 0, c(222, 226, 230), M.Metal)
			Q(4.6, 2, 6.6, 20.6, 0.4, c(222, 226, 230), M.Metal, PI / 2)
			for i = 0, 2 do
				local w = PI / 2 + i * 2 * PI / 3
				K(1.5, 5, 0.5, 6.6 + math.cos(w) * 2.9, 20.6 - 2.5 + math.sin(w) * 2.9, 2.9, c(240, 242, 246), M.Metal, nil, nil, w - PI / 2)
			end
			R(1, 1.8, 6.6, 20.6, 3, RORANGE, M.Metal)
			anBlickwand(b)
			-- Schaltschrank mit zwei Türen, dicke Kabel hinauf zum Lüfter
			kiste(3, 5.6, -3.4, 1, c(150, 158, 172), M.Metal)
			kiste(2.6, 4.4, -0.4, 1, c(92, 148, 180), M.Metal, 0.5)
			rohr(4.8, 1, -3.4, 6.6, RSTAHL[1], M.Metal)
			rohr(10, 0.7, 4.6, 1, RORANGE, M.Metal)
		end,
	},
	-- Kranhaus: gelber Baukran mit langem Ausleger, am Haken hängt ein Betonrohr
	kran = {
		wand = { wand = RBETON, sturz = { RGELB, M.Metal }, bruestung = { RGELB, M.Metal } },
		bau = function(b)
			sockel(0.8, { c(70, 74, 88), M.Metal })
			ecken(0.8, 1.4, 0.42, { RGELB, M.Metal })
			platte(1.4, 0.5, { c(70, 74, 88), M.Metal })
			K(2, 11, 2, -6, 12.6, 0, RGELB, M.Metal)
			K(24, 1.3, 1.6, 3.4, 22, 0, RGELB, M.Metal)
			K(4, 3, 3, -7.6, 21, 0, c(70, 74, 88), M.Metal)
			K(1.2, 1.4, 1.2, -6, 23, 0, RGELB, M.Metal)
			S(3.6, 0.3, 9, 18.6, 0, c(70, 74, 88), M.Metal)
			Q(7, 3, 9, 17.2, 0, RORANGE, M.Metal, PI / 2)
			K(3, 2.8, 2.6, -2.8, 19.4, 0, c(150, 196, 220), M.Metal)
			anBlickwand(b)
			-- Stahlträger und Rohre liegen auf zwei Konsolen
			Zg.schmuck(true)
			beide(function(u) kiste(0.7, 5.6, u * 5, 2.2, c(70, 74, 88), M.Metal, 0.3) end)
			Zg.schmuck(false)
			quer(14, 1.2, 0, 3.6, RORANGE, M.Metal)
			quer(12.6, 1, 0.5, 5.6, c(150, 158, 172), M.Metal)
			kiste(13.2, 0.9, -0.3, 7, c(176, 112, 74), M.CorrodedMetal, 0.52)
		end,
	},
}

-- ---------- Polarstation ----------
local PORANGE: Stoff = { c(224, 122, 74), M.WoodPlanks, "BD_Bretter" }
local PBLAU: Stoff = { c(84, 132, 166), M.WoodPlanks, "BD_Bretter" }
local PWEISS = c(242, 246, 250)
local PSTAHL = c(112, 122, 138)
F.Polarstation = {
	-- Funkhaus: eine riesige Empfangsschüssel schaut schräg in den Himmel
	funkraum = {
		wand = { wand = PORANGE, sturz = { PWEISS, M.Wood }, pfosten = { PWEISS, M.Wood } },
		bau = function(b)
			sockel(1.2, { c(150, 154, 160), M.Concrete })
			platte(1.4, 0.8, { PWEISS, M.Snow })
			S(4.4, 3.4, -1, 12.8, 0, PSTAHL, M.Metal)
			Zg.grund(b * CFrame.new(-1, 19, 0) * CFrame.Angles(-0.7, 0, 0))
			R(1, 14, 0, 0, 0, PWEISS, M.Metal)
			R(0.6, 15, 0, 0, -0.4, PSTAHL, M.Metal)
			R(0.7, 10, 0, 0, 0.4, c(206, 216, 228), M.Metal)
			T(0, 0, 0.4, 0, 0, 5, 0.6, PSTAHL, M.Metal)
			B(1.9, 0, 0, 5.4, PORANGE[1])
			Zg.grund(b)
			S(9, 0.5, 9.4, 12.6, -5, PSTAHL, M.Metal)
			Zg.fein(true)
			S(0.9, 0.8, 9.4, 21.4, -5, c(230, 74, 60), M.Neon)
			Zg.fein(false)
			anBlickwand(b)
			-- liegender Heizöltank auf zwei Füßen, Leitung zum Dach
			quer(7.4, 1.5, -1.6, 3.6, c(206, 212, 220), M.Metal)
			beide(function(u) kiste(0.8, 3.1, u * 2.4 - 1.6, 0.6, PSTAHL, M.Metal, 0.58) end)
			rohr(7.4, 0.6, 4, 3.4, PSTAHL, M.Metal)
		end,
	},
	-- Schneemobil-Schuppen: hohes Schleppdach voller Schnee, hinten die Raupenkette mit ihren Rädern
	schneemobil = {
		wand = { wand = PBLAU, pfosten = { c(96, 74, 60), M.Wood }, bruestung = { c(96, 74, 60), M.Wood, "BD_Balken" } },
		bau = function(b)
			sockel(0.9, { c(96, 74, 60), M.Wood })
			ecken(0.9, 1.1, 0.34, { PWEISS, M.Wood })
			platte(0.6, 0.8, { c(96, 74, 60), M.Wood })
			V(24.6, 8, 18.4, 0, 11.9, 0, PBLAU[1], M.WoodPlanks)
			K(26, 0.9, 21.4, 0, 15.75, -0.2, PWEISS, M.Snow, -0.41)
			K(3.2, 7.6, 3.2, 7.6, 14.6, -3.4, c(150, 154, 160), M.Concrete)
			K(4, 0.8, 4, 7.6, 22.1, -3.4, PWEISS, M.Snow)
			anBlickwand(b)
			-- Kanister auf einem Bord, darunter Schneeschaufel und Abschleppseil
			kiste(9.4, 0.5, -1.4, 4.4, c(96, 74, 60), M.Wood, 0.58)
			for i = 0, 2 do kiste(2, 2.7, -4.6 + i * 2.7, 4.9, if i == 1 then c(214, 178, 84) else c(190, 78, 62), M.Metal, 0.52 - i * 0.02) end
			stab(5.4, 4.8, 8.8, 0.42, c(150, 112, 80), M.Wood)
			kiste(2, 2.2, 5.5, 0.6, c(150, 160, 172), M.Metal, 0.5, 0.06)
		end,
	},
}

-- ---------- Schrottplatz ----------
local OROST: Stoff = { c(176, 130, 98), M.CorrodedMetal, "BD_BlechAlt" }
local OTRAEGER: Stoff = { c(116, 104, 94), M.CorrodedMetal, "BD_Traeger" }
local OBLAU: Stoff = { c(92, 150, 166), M.Metal, "BD_Blech" }
local OGRAU = c(84, 92, 108)
F.Schrottplatz = {
	-- Hebebühne: auf dem Dach parkt ein ganzer alter Wagen auf einer Rampe
	hebebuehne = {
		wand = { blickwand = { c(110, 146, 156), M.CorrodedMetal, "BD_BlechAlt" }, wand = OBLAU, sturz = { c(238, 186, 78), M.Metal }, bruestung = OTRAEGER },
		bau = function(b)
			sockel(1, OTRAEGER)
			ecken(1, 1.3, 0.4, { c(238, 186, 78), M.Metal })
			platte(1, 0.6, { OGRAU, M.Metal })
			V(9, 2.4, 20, 0, 12.3, 0, OTRAEGER[1], M.CorrodedMetal, PI / 2)
			Zg.grund(b * CFrame.new(0, 14.9, 0) * CFrame.Angles(0, 0, 0.12))
			K(17, 2.6, 7.6, 0, 0.4, 0, c(196, 84, 68), M.Metal)
			K(9.4, 2.8, 6.8, -0.6, 2.95, 0, c(196, 84, 68), M.Metal)
			K(9.7, 1.5, 7.1, -0.6, 3.5, 0, c(150, 196, 210))
			for _, x in { -5, 5 } do
				R(8.2, 3.4, x, 0.6, 0, c(46, 48, 58))
				R(8.5, 1.7, x, 0.6, 0, c(190, 196, 204), M.Metal)
			end
			anBlickwand(b)
			-- alte Auspuffrohre hängen an einer Schiene
			kiste(12.6, 0.6, 0, 8.5, OGRAU, M.Metal, 0.5)
			for i, x in { -4, -0.4 } do
				rohr(6.4 - i * 0.6, 0.5, x, 2 + i * 0.6, c(150, 128, 112), M.Metal)
				rohr(2.8, 1.4, x, 3.4 + i * 0.4, if i == 1 then c(176, 184, 194) else c(166, 116, 84), M.Metal)
			end
			kiste(2.6, 4.4, 4.2, 1, c(196, 84, 68), M.Metal, 0.52)
		end,
	},
	-- Riesenkopf: das Dach ist der Kopf eines alten Roboters, ein Auge leuchtet noch
	riesenkopf = {
		wand = { wand = OROST, pfosten = { OGRAU, M.Metal }, bruestung = { OGRAU, M.Metal } },
		bau = function(b)
			sockel(1.4, { OGRAU, M.Metal })
			platte(1.2, 0.5, { OGRAU, M.Metal })
			K(15, 8.4, 11, 0, 12.4, 0, OROST[1], M.CorrodedMetal)
			K(12.4, 1.6, 9, 0, 20.7, 0, c(150, 104, 78), M.CorrodedMetal)
			for _, u in SEITEN do
				R(11.7, 3.4, u * 3.4, 17.6, 0, OGRAU, M.Metal)
				R(12, 2.3, u * 3.4, 17.6, 0, if u < 0 then c(110, 236, 255) else c(46, 48, 58), if u < 0 then M.Neon else nil)
			end
			Q(18, 4, 0, 16.4, 0, OGRAU, M.Metal)
			K(8, 1.6, 11.6, 0, 13.4, 0, c(46, 48, 58))
			S(4, 0.5, 4, 22.2, 0, c(190, 196, 204), M.Metal)
			B(1.4, 4, 26.4, 0, c(230, 84, 66))
			anBlickwand(b)
			-- ein ausgebauter Roboterarm hängt an der Wand
			kiste(2.6, 2, -4.6, 7.4, OGRAU, M.Metal, 0.5)
			T(-4.4, 8, 0.1, -1, 3.6, 0.1, 0.92, c(190, 196, 204), M.Metal)
			rohr(1.5, 1.5, -0.8, 2.6, OTRAEGER[1], M.CorrodedMetal)
			T(-0.8, 3.4, 0.12, 3.4, 5.6, 0.12, 0.8, c(214, 158, 76), M.Metal)
			beide(function(u) T(3.4, 5.6, 0.14, 5.4, 5.8 + u * 1.1, 0.14, 0.5, OGRAU, M.Metal) end)
		end,
	},
}

-- ---------- Großstadt ----------
local SZIEGEL: Stoff = { c(186, 100, 82), M.Brick, "BD_Backstein" }
local SPUTZ: Stoff = { c(226, 214, 192), M.Concrete, "BD_Beton" }
local SGRAU: Stoff = { c(150, 152, 158), M.Concrete, "BD_BetonFleck" }
F["Großstadt"] = {
	-- Waschsalon: Schaum quillt aus einem Bottich auf dem Dach, hinten die runde Tür einer Waschmaschine
	waschsalon = {
		wand = { wand = { c(158, 196, 214), M.Concrete, "BD_Beton" }, sturz = { c(238, 242, 246), M.Metal }, bruestung = { c(238, 242, 246), M.Metal } },
		bau = function(b)
			sockel(1, SGRAU)
			band(0.6, 0.5, { c(66, 130, 190), M.Metal })
			platte(0.8, 0.6, { c(238, 242, 246), M.Metal })
			S(3.4, 15, 0, 12, 0, c(66, 130, 190), M.Metal)
			S(0.8, 16, 0, 14.9, 0, c(238, 242, 246), M.Metal)
			for i, p in { { 0, 17.6, 0, 7.6 }, { -4.4, 16.4, 1.6, 5.4 }, { 4.6, 16.4, -1, 5.8 }, { 1.6, 16, 4.6, 4.4 }, { 1.4, 21.8, 0.6, 4 } } do B(p[4], p[1], p[2], p[3], if i % 2 == 0 then c(214, 236, 248) else c(246, 250, 254)) end
			anBlickwand(b)
			-- Handtücher und Laken an der Wäscheleine, daneben das dicke Abluftrohr
			Zg.schmuck(true)
			quer(10.4, 0.26, -1.8, 8.3, c(238, 242, 246), M.Metal)
			Zg.schmuck(false)
			for i, q in { { -5.2, 3.6, c(214, 226, 234) }, { -2.2, 4.6, c(92, 142, 186) }, { 1.2, 3.1, c(226, 178, 104) } } do K(2.6, q[2] :: number, 0.2, q[1] :: number, 8.4 - (q[2] :: number), 0.4 - i % 2 * 0.05, q[3] :: Color3, M.Leather, 0.03, nil, i * 0.03 - 0.05) end
			rohr(8, 1.5, 5.6, 2.6, c(168, 176, 184), M.Metal)
		end,
	},
	-- Feuerwache: roter Schlauchturm mit Umgang, Leiter und Sirene
	feuerwache = {
		wand = { wand = SZIEGEL, sturz = SPUTZ, pfosten = SPUTZ },
		bau = function(b)
			sockel(1.5, SGRAU)
			ecken(1.5, 1.5, 0.44, SPUTZ)
			platte(1.2, 0.6, SPUTZ)
			K(7.4, 9, 7.4, -6.4, 12.4, 0, SZIEGEL[1], M.Brick)
			K(9, 0.9, 9, -6.4, 21.2, 0, SPUTZ[1], M.Concrete)
			K(6, 2.4, 6, -6.4, 22, 0, c(206, 66, 58), M.Metal)
			S(1.6, 1.8, -6.4, 24.3, 0, c(86, 160, 255), M.Neon)
			K(12, 3, 9, 4.4, 12.4, 0, c(206, 66, 58), M.Metal)
			beide(function(v) K(14.4, 0.5, 0.5, 4, 16.9, v * 1.4, c(214, 218, 224), M.Metal, nil, nil, 0.14) end)
			for i = 0, 2 do K(0.5, 0.4, 3, 0 + i * 4, 16.4 + i * 0.56, 0, c(214, 218, 224), M.Metal) end
			anBlickwand(b)
			-- Löschschläuche hängen zum Trocknen an der Schiene, unten der Wasseranschluss
			kiste(11, 0.6, -0.6, 8.9, c(150, 156, 164), M.Metal, 0.5)
			for i, h in { 6.4, 5.4, 7 } do rohr(h, 0.8, -5.4 + i * 1.7, 9 - h, if i == 2 then c(206, 190, 150) else c(182, 78, 64), M.Leather) end
			rohr(3.1, 1.4, 4, 1, c(206, 66, 58), M.Metal)
		end,
	},
	-- Bäckerei: drei Brote, so lang wie das Haus, liegen auf dem Dach gestapelt
	baeckerei = {
		wand = { blickwand = { c(196, 142, 116), M.Brick, "BD_Backstein" }, wand = SPUTZ, bruestung = { c(132, 186, 178), M.WoodPlanks }, pfosten = { c(132, 186, 178), M.WoodPlanks } },
		bau = function(b)
			local brot, kruste = c(226, 186, 134), c(198, 150, 98)
			sockel(0.8, SGRAU)
			band(0.8, 0.52, { c(132, 186, 178), M.WoodPlanks })
			platte(0.8, 0.9, { c(188, 138, 90), M.WoodPlanks })
			K(24, 1.2, 17, 0, 12, 0, kruste, M.WoodPlanks)
			beide(function(v) Q(22, 7, 0, 16.4, v * 3.9, kruste) end)
			Q(17, 7, 0, 21.6, 0, brot)
			beide(function(u) B(6.9, u * 8.5, 21.6, 0, brot) end)
			for i = -1, 1 do Q(1.3, 7.3, i * 5, 21.6, 0, c(246, 214, 152), nil, 0.35) end
			anBlickwand(b)
			-- Mehlsäcke lehnen gestapelt an der Wand, daneben das Rohr vom Ofen
			for i, p in { { -3.4, 1.75 }, { -0.2, 1.75 }, { -1.8, 3.1 } } do quer(3, 1.45, p[1], p[2], if i == 2 then c(214, 194, 158) else c(232, 218, 186), M.Leather) end
			rohr(9.8, 1.4, 5, 1, c(150, 118, 96), M.Metal)
		end,
	},
}

-- ---------- Neon-Distrikt ----------
local ELILA, ENACHT, ECYAN, EPINK = c(132, 112, 196), c(70, 64, 112), c(84, 226, 255), c(255, 98, 196)
F["Neon-Distrikt"] = {
	-- Schuhladen: ein Turnschuh, länger als jeder Wagen, steht auf dem Dach
	schuhladen = {
		wand = { wand = { c(222, 226, 238), M.Concrete, "BD_BetonFleck" }, sturz = { c(240, 140, 60), M.Metal }, bruestung = { ENACHT, M.Metal } },
		bau = function(b)
			local weiss, orange = c(240, 242, 248), c(240, 140, 60)
			sockel(0.9, { ENACHT, M.Metal })
			band(0.5, 0.5, { ECYAN, M.Neon })
			platte(1, 0.5, { ENACHT, M.Metal })
			K(21, 1.8, 8.6, 0, 12.6, 0, weiss)
			K(21.3, 0.6, 9, 0, 13.3, 0, ECYAN)
			K(12, 4, 7.6, 4, 14.3, 0, orange)
			K(7.4, 3.4, 7.2, 6.4, 18.2, 0, orange)
			V(7.6, 4, 9, -6.4, 14.3, 0, weiss, nil, PI / 2)
			K(6.4, 1, 8, -1.4, 18.2, 0, EPINK, nil, nil, nil, 0.5)
			K(6, 1.4, 8, 3.6, 15.4, 0, ECYAN, nil, nil, nil, 0.35)
			K(7.8, 0.8, 7.6, 6.4, 21.4, 0, ENACHT)
			anBlickwand(b)
			-- angelieferte Kartons stapeln sich unter einem Vordach
			vordach(12, -0.6, { c(240, 140, 60), M.Metal })
			for i, p in { { -3.6, 0.8, 3.8, 2.5 }, { 0.4, 0.8, 3.4, 2 }, { -2.8, 3.3, 3.2, 1.8 } } do kiste(p[3], p[4], p[1], p[2], ({ c(188, 150, 108), c(206, 170, 126), c(172, 134, 96) })[i], M.WoodPlanks, 0.58 - i * 0.03, 0.02 * (2 - i)) end
		end,
	},
	-- Musikladen: sieben bunte Säulen, verschieden hoch wie bei einer laufenden Klanganzeige
	musikladen = {
		wand = { blickwand = { c(112, 104, 156), M.Concrete, "BD_PutzBlatt" }, wand = { ENACHT, M.Metal }, pfosten = { EPINK, M.Metal }, bruestung = { ELILA, M.Metal } },
		bau = function(b)
			sockel(1.2, { ELILA, M.Metal })
			ecken(1.2, 1.2, 0.36, { ELILA, M.Metal })
			platte(1.4, 0.6, { ENACHT, M.Metal })
			for i, h in { 4, 7.4, 5, 10.4, 6.6, 8.6, 3.4 } do
				K(2.5, h, 9, (i - 4) * 3.2, 12.6, 0, ({ EPINK, ELILA, ECYAN })[i % 3 + 1])
			end
			for i, h in { 7.4, 10.4, 8.6 } do K(2.7, 0.6, 9.3, ({ -6.4, 0, 6.4 })[i], 12.6 + h - 0.4, 0, c(250, 220, 110), M.Neon) end
			anBlickwand(b)
			-- zwei Lautsprecherboxen, dahinter Kabel zum Dach
			beide(function(u)
				kiste(3.8, 6, u * 3.2, 1.2, c(48, 46, 62), M.WoodPlanks, 0.46)
				R(0.24, 2.7, u * 3.2, 3.1, 0.47, c(104, 104, 122), M.Metal)
			end)
			quer(10, 0.5, 0, 8.4, ELILA, M.Metal)
		end,
	},
	-- Nudelküche: die Suppenschüssel steht auf dem Dach, zwei Stäbchen ragen nebeneinander heraus
	nudelkueche = {
		wand = { wand = { c(196, 78, 74), M.Concrete, "BD_PutzBlatt" }, sturz = { c(240, 236, 224), M.Metal }, bruestung = { c(150, 104, 76), M.WoodPlanks, "BD_Kistenholz" } },
		bau = function(b)
			local blau = c(66, 120, 196)
			sockel(0.8, { c(150, 104, 76), M.WoodPlanks })
			platte(0.8, 1, { c(150, 104, 76), M.WoodPlanks })
			rund(12, { { 0.9, 9 }, { 1.7, 12 }, { 1.7, 15 }, { 1.7, 17.2 } }, blau, M.SmoothPlastic, c(240, 236, 224), M.SmoothPlastic)
			S(0.8, 18.2, 0, 18, 0, c(240, 236, 224))
			S(0.5, 16.4, 0, 18.5, 0, c(240, 176, 92))
			for i = 0, 1 do K(11 - i * 2, 1, 2, 0, 18.6, i * 4 - 4, c(255, 224, 140), nil, nil, i * 0.3 + 0.2) end
			B(4.4, -4, 19, 3.4, c(248, 246, 238))
			for i = 0, 1 do T(2.4, 18.6, 1 + i * 1.8, 10.4, 25.6, -1 + i * 1.8, 0.8, c(160, 96, 62), M.Wood) end
			anBlickwand(b)
			-- Dunstrohr aus der Küche, zwei Gasflaschen und Gemüsekisten
			rohr(7.6, 1.5, -4.6, 3.6, c(176, 182, 192), M.Metal)
			beide(function(u) rohr(3.8, 1.4, 0.4 + u * 0.95, 0.9, if u < 0 then c(120, 150, 170) else c(206, 170, 92), M.Metal) end)
		end,
	},
}

-- ---------- Tempelruinen ----------
local USTEIN: Stoff = { c(206, 194, 160), M.Limestone }
local UDUNKEL: Stoff = { c(168, 154, 122), M.Limestone }
local UMOOS, UMOOSH, UWURZEL = c(98, 144, 82), c(132, 176, 96), c(136, 104, 76)
F.Tempelruinen = {
	-- Wurzelhalle: ein uralter Baum wächst durch das Dach, die Wurzeln laufen die Wand hinunter
	wurzelhalle = {
		wand = { blickwand = { c(196, 186, 158), M.Brick, "BD_Quader" }, wand = USTEIN, bruestung = { UMOOS, M.Grass }, pfosten = UDUNKEL },
		bau = function(b)
			sockel(1.6, UDUNKEL)
			platte(1.2, 0.6, UDUNKEL)
			K(19, 0.8, 14, 0, 12.4, 0, UMOOSH, M.Grass)
			S(6.4, 4, 0, 12.9, 0, UWURZEL, M.Wood)
			beide(function(u) T(u * 1, 16.4, 0, u * 6, 20.4, u * 1.6, 1.8, UWURZEL, M.Wood) end)
			for i, p in { { 0, 22, 0, 9.4 }, { -6.6, 21, -1.8, 7.6 }, { 6.6, 21.2, 1.8, 8 }, { 0.6, 20.6, 4.8, 6.4 } } do B(p[4], p[1], p[2], p[3], if i % 2 == 0 then UMOOSH else UMOOS, M.LeafyGrass) end
			T(-1.4, 13.6, 0, -11.4, 12.7, 2, 1.6, UWURZEL, M.Wood)
			anBlickwand(b)
			-- Wurzeln des Baums auf dem Dach wachsen an der Wand herunter, jede anders weit
			Zg.schmuck(true)
			T(-5.2, 10.9, 0, -4.1, 1.7, 0, 1.15, UWURZEL, M.Wood, true)
			T(-1.4, 10.9, 0, -2.6, 4.2, 0.05, 0.95, UWURZEL, M.Wood, true)
			T(1.2, 10.9, 0, 3.4, 5.8, 0.1, 0.8, UWURZEL, M.Wood, true)
			Zg.schmuck(false)
		end,
	},
	-- Fossilienhaus: das Gerippe eines Riesensauriers wölbt sich über das Dach
	fossil = {
		wand = { wand = { c(196, 168, 124), M.Sandstone }, sturz = USTEIN, bruestung = USTEIN },
		bau = function(b)
			local knochen = c(248, 238, 212)
			sockel(1, USTEIN)
			platte(1, 0.7, { c(168, 142, 104), M.Sandstone })
			Q(25, 1.7, 0, 20.6, 0, knochen)
			for i = -1.5, 1.5 do
				local h = 20.4 - math.abs(i) * 0.2
				beide(function(v)
					T(i * 6.4, h, v * 0.4, i * 6.4, h - 2.4, v * 7.6, 1, knochen)
					T(i * 6.4, h - 2, v * 7.5, i * 6.4, 12.1, v * 6.8, 0.9, knochen)
				end)
			end
			anBlickwand(b)
			-- für die Ausgrabung: Bohlen, eine Schaufel und ein geborgener Stoßzahn lehnen an der Wand
			Zg.schmuck(true)
			kiste(6.4, 2.4, -3.4, 0.9, c(158, 122, 86), M.WoodPlanks)
			stab(5.6, 4.9, 8.6, 0.42, c(150, 112, 80), M.Wood)
			kiste(1.9, 2, 5.6, 0.6, c(150, 156, 160), M.Metal, 0.52, 0.08)
			T(-1, 1.8, -0.02, 2.6, 8.8, -0.06, 1.1, c(248, 238, 212), nil, true)
			Zg.schmuck(false)
		end,
	},
}

-- ---------- Vulkankrater (Forschungshütten) ----------
local VBLECH: Stoff = { c(170, 164, 154), M.Metal, "BD_Blech" }
local VGELB: Stoff = { c(226, 170, 74), M.Metal, "BD_Blech" }
local VHOLZ: Stoff = { c(146, 112, 84), M.WoodPlanks, "BD_Kistenholz" }
local VDUNKEL = c(88, 84, 88)
F.Vulkankrater = {
	-- Pumpenhaus: ein Pumpenbock nickt über dem Dach, darunter der rote Kolben
	magmapumpe = {
		wand = { wand = VBLECH, sturz = { VDUNKEL, M.Metal }, bruestung = { c(196, 96, 72), M.Metal } },
		bau = function(b)
			sockel(1.2, { VDUNKEL, M.Metal })
			ecken(1.2, 1.2, 0.36, { c(196, 96, 72), M.Metal })
			platte(1, 0.6, { VDUNKEL, M.Metal })
			for _, v in SEITEN do beide(function(u) T(u * 3.6, 12.2, v * 2.4, 0, 21.4, v * 0.9, 0.9, VGELB[1], M.Metal) end) end
			K(21, 1.6, 2, 0, 20.7, 0, VGELB[1], M.Metal, nil, nil, 0.14)
			V(5, 6, 4, 10.8, 18.8, 0, VGELB[1], M.Metal, PI / 2)
			S(6.4, 0.9, 10.4, 12.4, 0, c(190, 196, 204), M.Metal)
			S(3, 3.4, 10.4, 12.2, 0, c(196, 96, 72), M.Metal)
			K(4.4, 3.4, 4.4, -9, 16, 0, c(196, 96, 72), M.Metal)
			anBlickwand(b)
			-- Pumpenrohre mit Querleitung und Ventilkasten
			rohr(9.8, 1.4, -4.6, 1.1, c(196, 96, 72), M.Metal)
			Zg.schmuck(true)
			quer(8.4, 1, -0.4, 6.8, c(176, 182, 190), M.Metal)
			Zg.schmuck(false)
			rohr(6.2, 1, 3.8, 1.1, c(176, 182, 190), M.Metal)
			kiste(2.4, 2, -0.6, 5.8, VDUNKEL, M.Metal, 0.58)
		end,
	},
	-- Bohrhaus: der Bohrkopf steht als stählerne Spitze auf dem Dach
	bohrer = {
		wand = { wand = VHOLZ, sturz = VGELB, pfosten = VGELB },
		bau = function(b)
			sockel(1.5, { c(122, 116, 116), M.Rock })
			band(0.7, 0.5, { VDUNKEL, M.Metal })
			platte(0.9, 0.7, { VDUNKEL, M.Metal })
			rund(12.2, { { 1.6, 15 }, { 2, 12.6 }, { 2, 10.2 }, { 2, 7.8 }, { 2, 5.4 }, { 2.2, 3 } }, c(184, 188, 196), M.Metal, VGELB[1], M.Metal)
			for i = 0, 3 do
				local w = i * PI / 2 + 0.5
				K(2.4, 2, 2.4, math.cos(w) * (7 - i * 0.9), 13.2 + i * 1.8, math.sin(w) * (7 - i * 0.9), VDUNKEL, M.Metal, nil, -w)
			end
			anBlickwand(b)
			-- Bohrstangen stehen in einem Kasten
			Zg.schmuck(true)
			kiste(9.6, 2, -0.6, 0.8, c(120, 116, 124), M.Metal, 0.58)
			for i = 0, 3 do
				Zg.schmuck(i % 2 == 1)
				rohr(8.6 - i % 3 * 1, 1, -4 + i * 2.2, 0.8, if i % 2 == 0 then c(176, 182, 190) else c(214, 158, 84), M.Metal)
			end
			Zg.schmuck(false)
		end,
	},
}

-- ---------- Atomsiedlung ----------
local AMINT: Stoff = { c(158, 214, 198), M.SmoothPlastic }
local ACREME: Stoff = { c(252, 240, 214), M.SmoothPlastic }
local AROSA = c(246, 156, 152)
F.Atomsiedlung = {
	-- Fernsehzimmer: Dach wie zwei offene Flügel, darauf die Fühler der Antenne, hinten ein Bildschirm
	fernsehzimmer = {
		wand = { blickwand = { c(158, 206, 192), M.WoodPlanks, "BD_Bretter" }, wand = AMINT, pfosten = { c(176, 122, 82), M.WoodPlanks, "BD_Bretter" }, bruestung = { c(176, 122, 82), M.WoodPlanks, "BD_Bretter" } },
		bau = function(b)
			sockel(0.8, { c(196, 188, 176), M.Concrete })
			platte(0.5, 0.4, ACREME)
			beide(function(u)
				V(20, 4.4, 13, u * 6.5, 11.8, 0, ACREME[1], nil, u * PI / 2)
				K(14.4, 0.6, 21, u * 6.8, 14, 0, AROSA, nil, nil, nil, u * 0.327)
			end)
			S(9, 0.7, 0, 12.2, 0, c(170, 178, 188), M.Metal)
			for i = 0, 2 do K(9 - i * 2, 0.4, 0.4, 0, 17 + i * 1.7, 0, c(170, 178, 188), M.Metal) end
			B(1.5, 0, 21.8, 0, c(255, 206, 110))
			anBlickwand(b)
			-- Klimagerät, Stromzähler mit Leitung und ein Pflanzkasten mit Kakteen
			kiste(4.6, 2.9, -3, 5.2, c(214, 210, 198), M.Metal, 0.5)
			kiste(3.8, 2, -3, 5.65, c(150, 154, 156), M.Metal, 0.56)
			Zg.schmuck(true)
			rohr(9.6, 0.6, 5.8, 1, c(170, 178, 188), M.Metal)
			Zg.schmuck(false)
			Zg.schmuck(true)
			kiste(7, 1.5, -1.4, 0.6, c(196, 124, 92), M.Brick, 0.58)
			Zg.schmuck(false)
			for i = 0, 1 do rohr(2.8 - i * 0.9, 1.1, -3 + i * 2.6, 2, c(96, 142, 100)) end
		end,
	},
	-- Eisdiele: rundes flaches Dach mit rosa Rand, darauf eine Eistüte mit drei Kugeln
	eisdiele = {
		wand = { blickwand = { c(240, 178, 170), M.WoodPlanks, "BD_Bretter" }, wand = { c(250, 190, 184), M.SmoothPlastic }, sturz = ACREME, bruestung = ACREME },
		bau = function(b)
			sockel(1.1, ACREME)
			band(0.7, 0.5, AMINT)
			platte(0.6, 0.5, ACREME)
			S(1.4, 21.6, 0, 11.9, 0, AROSA)
			rund(13.2, { { 1.7, 2 }, { 1.7, 3.4 }, { 1.7, 4.8 } }, c(214, 148, 78), M.SmoothPlastic, c(232, 172, 98), M.SmoothPlastic)
			for i, p in { { -1.4, 19.2, c(255, 170, 190) }, { 1.4, 19.2, c(255, 246, 220) }, { 0, 21.7, c(156, 104, 74) } } do B(4.2, p[1] :: number, p[2] :: number, 0, p[3] :: Color3) end
			B(1.3, 0, 24, 0, c(214, 72, 62))
			anBlickwand(b)
			-- Milchkannen auf einer Rampe unter dem Vordach, daneben Obstkisten
			vordach(12.6, 0, { AMINT[1], M.Metal })
			kiste(12, 1.3, 0, 0.6, c(196, 188, 176), M.Concrete, 0.58)
			for i = 0, 1 do rohr(3 - i * 0.5, 1.5, -4 + i * 2.1, 1.9, c(184, 190, 198), M.Metal) end
			kiste(4.4, 2.6, 2.6, 1.9, c(184, 132, 88), M.WoodPlanks, 0.54)
		end,
	},
}

return F
