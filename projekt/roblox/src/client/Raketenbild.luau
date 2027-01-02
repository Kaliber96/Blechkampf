--!strict
-- Raketenkrieg: so sehen die Raketen aus, so klingen sie, und das passiert beim Einschlag.
-- Jede Art hat ihr eigenes Modell: Der Titan zeigt Haifischzähne und hat vier Zusatzraketen, die Tarnkappe Flügel und eine blasse Flamme, der Magnet
-- ein Hufeisen, der Heuler (acht kleine Pfeif-Raketen, nur in Roblox) sieht aus wie eine Silvesterrakete. Dazu der Rauchstoß am Silo, die Rauchspur am
-- Himmel, ein Zielkreis am Boden kurz vor dem Einschlag, das Pfeifen der kleinen Raketen und für jede Art ein eigener Einschlag.
-- Alles nur auf dem eigenen Rechner. Wo eine Rakete fliegt und was sie trifft, entscheidet allein der Server (server/Raketen.luau).
-- Vorn ist −Z. Von jeder Art gibt es eine Vorlage je Grafik-Stufe; eine Salve kopiert sie nur noch.
local os = require(game:GetService("ReplicatedStorage").Shared.Uhr).os -- die Spieluhr (steht in der Pause)
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RS = game:GetService("ReplicatedStorage")
local D: any = require(RS.Shared.Daten)
local R = require(RS.Shared.Regeln)
local RD: any = require(RS.Shared.RaketenDaten)
local Form = require(RS.Shared.Form)
local Leistung = require(script.Parent.Leistung)
local Effekte = require(script.Parent.Effekte)
local Ton = require(script.Parent.Ton)
local Rkknall = require(script.Parent.Rkknall)
local Knallton = require(script.Parent.Knallton)
local Rkfinale = require(script.Parent.Rkfinale)
local W = Effekte.bausteine

local RB = {}
RB.raketen = {} :: { [any]: any } -- Nummer der Rakete → was dieser Rechner über sie weiß
RB.entschieden = false -- ein Kern ist gefallen: siehe RB.kernFaellt
local krieg = false -- hier flog oder knallte etwas vom Raketenkrieg: RB.alleWeg räumt auch Trümmer und Klang auf
RB.stoss = nil :: ((Vector3, number) -> ())? -- Ruck für die eigene Kamera (trägt Waffe.luau ein)
-- Beides trägt Basenbild.luau ein: was am Startschacht passieren soll („vor“ Luke auf, „zuendung“, „los“) und aus welchem Rohr die Abwehr schießt
RB.beiEinschlag = nil :: ((Vector3) -> ())? -- Kaufbau.luau: Schutzkuppel
RB.amSchacht = nil :: ((string, any) -> boolean)?
RB.ausRohr = nil :: ((any, any) -> Vector3?)?
RB.ZUENDUNG = 0.42 -- so viele Sekunden vor dem Abheben zündet das Triebwerk
RB.HEBT = 5 -- Studs: So weit drückt der Feuerstrahl sie bis zum Abheben schon hoch (nur im Bild; gut neun Zehntel davon sind nach einem Neuntel des Flugs wieder weg)
function RB.hebt(a: any): number return if a.lang > 11 then 0 else RB.HEBT end -- die ganz langen nicht: Ihre Spitze soll dort sein, wo der Server sie treffen lässt
RB.STEIGFLAMME = 2.5 -- im Steigflug ist die Flamme so viel länger als danach
RB.TRENN = 0.2 -- Streurakete: Bei diesem Anteil des Bogens lösen sich die fünf Sprengköpfe voneinander
RB.FAECHER = 4 -- Studs: So weit schwenken sie danach aus, bevor jeder sein Ziel nimmt
RB.PFEIFEN = 2.4 -- so viele Sekunden vor dem Einschlag beginnt ein Heuler zu pfeifen
RB.PFEIF_TEMPO = { 0.8, 0.3 } -- Tonhöhe am Anfang und beim Einschlag: gemessen fällt der Pfiff so von 2.800 auf 950 Hertz
-- Andere schwere Raketen pfeifen kurz, tief und leise: Kennung → Tonhöhe. Der Titan hat seine Sirene, die Tarnkappe verrät sich nicht
RB.PFEIFT = { hammer = 0.72, inferno = 0.8, bohrer = 0.95, doppel = 0.78, bunker = 0.64, koloss = 0.5 }
RB.PFEIFEN_KURZ = 1.5
RB.ANSCHWELLEN = 2 -- in den letzten Sekunden vor dem Einschlag wird das Brausen der Rakete bis zu zweieinhalb Mal so laut
RB.LICHTER = 3 -- höchstens so viele Raketen tragen ein Licht (nur auf „Hoch“)
RB.ZIELE = 16 -- höchstens so viele Zielkreise auf einmal
RB.VIELE = 24 -- ab so vielen Raketen am Himmel bekommt jede weitere nur noch das einfache Modell

local rgb = Color3.fromRGB
local NEON, GLATT, METALL = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Metal
local E = 1 / D.MASS
local WEISS, SCHWARZ, GELB = rgb(212, 216, 224), rgb(30, 33, 42), rgb(250, 198, 40) -- Weiß nicht heller: Im Feuerschein überstrahlte es sonst alle Einzelheiten

-- ---------- Werkzeug für die Modelle ----------
local LAENGS = CFrame.Angles(0, math.pi / 2, 0) -- Zylinder liegt längs der Rakete
local NACH_VORN, NACH_HINTEN = CFrame.Angles(-math.pi / 2, 0, 0), CFrame.Angles(math.pi / 2, 0, 0) -- wohin die Spitze eines Kegels zeigt
-- g = Maßstab, guete = Grafik-Stufe (3 alles, 2 ohne Kleinteile, 1 nur die Form)
local function werkzeug(wurzel: BasePart, g: number, guete: number): any
	local t: any = { guete = guete }
	local function an(p: BasePart, name: string, groesse: Vector3, lage: CFrame, farbe: Color3, mat: Enum.Material?, durch: number?): BasePart
		p.Name = name
		p.Size = groesse * g
		p.Color = farbe
		p.Material = mat or GLATT
		p.Transparency = durch or 0
		if mat == nil then p.Reflectance = 0.05 end
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Massless = false, false, false, false, false, true
		local l = CFrame.new(lage.Position * g) * lage.Rotation
		p.CFrame = l
		local v = Instance.new("Weld")
		v.Name = "Halt"
		v.Part0, v.Part1, v.C0 = wurzel, p, l
		v.Parent = p
		p.Parent = wurzel
		return p
	end
	function t.kasten(name: string, groesse: Vector3, lage: CFrame, farbe: Color3, mat: Enum.Material?, durch: number?): BasePart
		return an(Instance.new("Part"), name, groesse, lage, farbe, mat, durch)
	end
	-- d = Durchmesser, l = Länge, z = Mitte
	function t.rohr(name: string, d: number, l: number, z: number, farbe: Color3, mat: Enum.Material?, x: number?, y: number?): BasePart
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Cylinder
		return an(p, name, Vector3.new(l, d, d), CFrame.new(x or 0, y or 0, z) * LAENGS, farbe, mat)
	end
	function t.kegel(name: string, d: number, l: number, lage: CFrame, farbe: Color3, mat: Enum.Material?, durch: number?): BasePart
		local p = an(Instance.new("Part"), name, Vector3.new(d, l, d), lage, farbe, mat, durch)
		Form.netz(p, "kegel")
		return p
	end
	function t.nase(name: string, d: number, l: number, z: number, farbe: Color3, mat: Enum.Material?, x: number?, y: number?): BasePart
		return t.kegel(name, d, l, CFrame.new(x or 0, y or 0, z) * NACH_VORN, farbe, mat)
	end
	function t.ei(name: string, groesse: Vector3, lage: CFrame, farbe: Color3, mat: Enum.Material?): BasePart
		local p = an(Instance.new("Part"), name, groesse, lage, farbe, mat)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	-- n Flossen rund um den Rumpf: vorn schräg, hinten gerade. r = Abstand der Wurzel von der Mitte, ab = Winkel der ersten
	function t.flossen(n: number, name: string, spann: number, wurzelLang: number, dick: number, z: number, r: number, farbe: Color3, ab: number?)
		for i = 1, n do
			an(Instance.new("WedgePart"), name, Vector3.new(dick, spann, wurzelLang), CFrame.Angles(0, 0, (ab or 0) + (i - 1) * 2 * math.pi / n) * CFrame.new(0, r + spann / 2, z), farbe)
		end
	end
	-- Leitwerk kleiner Raketen: zwei gekreuzte Platten statt vier Flossen
	function t.kreuz(name: string, breit: number, lang: number, dick: number, z: number, farbe: Color3)
		for i = 0, 1 do an(Instance.new("Part"), name, Vector3.new(breit, dick, lang), CFrame.new(0, 0, z) * CFrame.Angles(0, 0, math.pi / 4 + i * math.pi / 2), farbe) end
	end
	-- Flamme: leuchtender Kegel, breites Ende an der Düse bei z; im Flug wird er länger und kürzer (flackern)
	function t.flamme(d: number, l: number, z: number, aussen: Color3, innen: Color3?, durch: number?, x: number?, y: number?)
		t.kegel("Flamme", d, l, CFrame.new(x or 0, y or 0, z + l / 2) * NACH_HINTEN, aussen, NEON, durch or 0.35)
		if innen and guete >= 2 then t.kegel("Flamme", d * 0.55, l * 0.6, CFrame.new(x or 0, y or 0, z + l * 0.3) * NACH_HINTEN, innen, NEON, 0) end
	end
	return t
end

-- ---------- Die Arten ----------
-- mass = Maßstab · lang, dick = Trefferkasten in Studs (etwas größer als das Modell) · heck = z der Düse in Studs · rollen = Drehung um die eigene Achse (rad/s)
-- spur = Rauchspur am Himmel { Breite, Sekunden, Farbe, Deckkraft } · rauch = Rauchballen hinter der Düse · glut = Farbe von Feuer und Licht
-- flug = Dröhnen { Lautstärke, Hörweite, Tonhöhe } · warnung = so viele Sekunden vorher erscheint der Zielkreis · kreisen = Schlängeln in Studs
export type Art = {
	mass: number, lang: number, dick: number, heck: number, rollen: number, farbe: Color3, bauen: (any) -> (),
	spur: { any }?, faden: { number }?, rauch: Color3?, glut: { Color3 }, flug: { number }?, warnung: number, ziel: Color3, kreisen: number?, klein: boolean?,
}
local FEUER_GLUT = { rgb(255, 132, 40), rgb(255, 238, 180) }
local WARNROT = rgb(255, 58, 40)
local ART: { [string]: Art } = {
	-- Spatz: weiß mit orangem Schnabel, Knopfaugen und roten Flossen
	spatz = { mass = 1.2, lang = 7.2, dick = 1.9, heck = 3.2, rollen = 0.7, farbe = WEISS, glut = FEUER_GLUT, spur = { 1.1, 2.6, rgb(226, 228, 234), 0.45 }, rauch = rgb(205, 208, 214),
		flug = { 0.5, 230, 1.15 }, warnung = 3.2, ziel = WARNROT, bauen = function(t: any)
			t.rohr("Rumpf", 1.15, 3.6, 0.3, WEISS)
			t.nase("Nase", 1.15, 1.6, -2.3, rgb(255, 146, 36))
			t.rohr("Ring", 1.2, 0.56, 1, rgb(222, 48, 42))
			t.flossen(if t.guete >= 2 then 4 else 2, "Flosse", 0.95, 1.5, 0.13, 1.5, 0.48, rgb(222, 48, 42), math.pi / 4)
			t.flamme(0.95, 2.8, 2.55, FEUER_GLUT[1], FEUER_GLUT[2])
			if t.guete < 2 then return end
			t.rohr("Ring", 1.19, 0.2, -1.42, SCHWARZ)
			t.nase("Duese", 1.05, 0.8, 2.3, SCHWARZ, METALL)
			if t.guete < 3 then return end
			for _, s in { -1, 1 } do
				t.ei("Auge", Vector3.new(0.34, 0.4, 0.4), CFrame.new(0.5 * s, 0.14, -1.05), rgb(255, 255, 255))
				t.ei("Auge", Vector3.new(0.24, 0.22, 0.22), CFrame.new(0.6 * s, 0.14, -1.12), SCHWARZ)
			end
		end },
	-- Hammer: olivgrün mit dickem Stahlkopf und gelben Warnringen
	hammer = { mass = 1.2, lang = 9.4, dick = 2.9, heck = 4.8, rollen = 0.4, farbe = rgb(98, 112, 66), glut = FEUER_GLUT, spur = { 1.7, 3, rgb(196, 194, 190), 0.4 }, rauch = rgb(150, 148, 146),
		flug = { 0.7, 280, 0.85 }, warnung = 3.6, ziel = WARNROT, bauen = function(t: any)
			local oliv, stahl = rgb(98, 112, 66), rgb(82, 88, 98)
			t.rohr("Rumpf", 1.35, 4.4, 1.2, oliv)
			t.rohr("Kopf", 2.1, 2.3, -2, stahl, METALL)
			t.ei("Nase", Vector3.new(2.1, 2.1, 1.7), CFrame.new(0, 0, -3.15), rgb(196, 50, 40))
			t.flossen(if t.guete >= 2 then 4 else 2, "Flosse", 1.25, 1.9, 0.18, 2.4, 0.6, rgb(70, 82, 48), math.pi / 4)
			t.flamme(1.25, 3.8, 3.95, FEUER_GLUT[1], FEUER_GLUT[2])
			t.rohr("Warnring", 2.17, 0.34, -2.7, GELB)
			if t.guete < 2 then return end
			t.rohr("Warnring", 2.17, 0.34, -1.35, GELB)
			t.kegel("Kopfkegel", 2.1, 1.1, CFrame.new(0, 0, -0.35) * NACH_HINTEN, rgb(76, 88, 52))
			t.nase("Duese", 1.35, 1, 3.6, SCHWARZ, METALL)
			if t.guete < 3 then return end
			t.rohr("Ring", 1.41, 0.3, 0.7, GELB)
			for i = 1, 6 do
				local w = i * math.pi / 3
				t.ei("Bolzen", Vector3.new(0.28, 0.28, 0.28), CFrame.new(math.cos(w) * 1.03, math.sin(w) * 1.03, -2.02), rgb(196, 202, 214), METALL)
			end
		end },
	-- Schwarm: sechs flinke orange-blaue Raketen, die umeinander kreisen
	schwarm = { mass = 1.3, lang = 5, dick = 1.6, heck = 1.75, rollen = 2.4, farbe = rgb(224, 228, 236), glut = FEUER_GLUT, spur = { 0.7, 2, rgb(232, 234, 240), 0.4 }, klein = true, kreisen = 1.7,
		flug = { 0.22, 170, 1.7 }, warnung = 2.8, ziel = WARNROT, bauen = function(t: any)
			t.rohr("Rumpf", 0.62, 2.1, 0.2, rgb(224, 228, 236))
			t.nase("Nase", 0.62, 1, -1.35, rgb(255, 132, 36))
			t.flamme(0.52, 1.7, 1.3, FEUER_GLUT[1], FEUER_GLUT[2])
			t.kreuz("Leitwerk", 1.75, 0.72, 0.1, 0.92, rgb(36, 74, 150))
			if t.guete >= 2 then t.rohr("Ring", 0.67, 0.26, -0.6, rgb(36, 74, 150)) end
		end },
	-- EMP: dunkler Rumpf mit drei leuchtenden Spulen und einer Glaskugel als Kopf, blaue Flamme
	emp = { mass = 1.25, lang = 8.6, dick = 2.1, heck = 3.5, rollen = 1.1, farbe = rgb(70, 190, 255), glut = { rgb(64, 160, 255), rgb(226, 246, 255) }, spur = { 1.2, 2.4, rgb(140, 205, 255), 0.55 },
		flug = { 0.45, 240, 1.35 }, warnung = 3.6, ziel = rgb(70, 190, 255), bauen = function(t: any)
			local blau, tief = rgb(70, 190, 255), rgb(44, 52, 72)
			t.rohr("Rumpf", 1, 4.4, 0.4, tief, METALL)
			for i = 0, if t.guete >= 2 then 2 else 1 do t.rohr("Spule", 1.5, 0.36, -1.05 + i * 1.2, blau, NEON) end
			t.ei("Kopf", Vector3.new(1.3, 1.3, 1.5), CFrame.new(0, 0, -2.35), rgb(96, 204, 255), NEON)
			t.flossen(3, "Flosse", 0.95, 1.35, 0.13, 1.9, 0.42, rgb(34, 66, 130))
			t.flamme(0.9, 2.8, 2.75, rgb(64, 160, 255), rgb(226, 246, 255))
			if t.guete < 2 then return end
			t.rohr("Kragen", 1.36, 0.22, -1.72, rgb(206, 214, 228), METALL)
			t.nase("Duese", 1, 0.8, 2.45, SCHWARZ, METALL)
			if t.guete < 3 then return end
			t.rohr("Antenne", 0.13, 1.1, -3.4, rgb(206, 214, 228), METALL)
			t.ei("Antennenkugel", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0, -3.95), blau, NEON)
		end },
	-- Titan: riesig, mit Haifischmaul, Augen, Warnringen und vier Zusatzraketen
	titan = { mass = 1.15, lang = 17, dick = 5, heck = 7.4, rollen = 0.16, farbe = rgb(74, 82, 100), glut = FEUER_GLUT, spur = { 3.8, 4.4, rgb(176, 172, 168), 0.3 }, rauch = rgb(122, 118, 116),
		flug = { 1, 430, 0.62 }, warnung = 6, ziel = WARNROT, bauen = function(t: any)
			local grau, rot = rgb(74, 82, 100), rgb(206, 44, 40)
			t.rohr("Rumpf", 3.2, 8.6, 1, grau)
			t.ei("Nase", Vector3.new(3.2, 3.2, 7), CFrame.new(0, 0, -3.3), grau)
			t.flossen(4, "Flosse", 1.9, 3, 0.26, 4, 1.5, rot)
			t.flamme(2.5, 7.4, 6.3, FEUER_GLUT[1], FEUER_GLUT[2])
			t.rohr("Warnring", 3.28, 0.5, 0.4, GELB)
			t.rohr("Warnring", 3.28, 0.5, 1.4, GELB)
			-- Zusatzraketen zwischen den Flossen
			for i = 0, 3 do
				local w = math.pi / 4 + i * math.pi / 2
				local x, y = math.cos(w) * 2.05, math.sin(w) * 2.05
				t.rohr("Zusatzrakete", 1.15, 5.2, 2.6, WEISS, nil, x, y)
				if t.guete >= 2 then
					t.nase("Zusatzspitze", 1.15, 1.6, -0.8, rot, nil, x, y)
					t.kegel("Flamme", 0.95, 3.4, CFrame.new(x, y, 6.9) * NACH_HINTEN, FEUER_GLUT[1], NEON, 0.25)
				end
			end
			if t.guete < 2 then return end
			t.rohr("Warnring", 3.26, 0.5, 0.9, SCHWARZ)
			t.nase("Duese", 2.9, 1.6, 5.7, SCHWARZ, METALL)
			-- Haifischmaul: links und rechts ein roter Schlund, darüber und darunter Zähne auf der Rundung der Nase
			local function haut(z: number, w: number, ab: number): Vector3 -- Punkt auf der Nase; w = Winkel nach unten, ab = so weit über der Haut
				local r = 1.6 * math.sqrt(math.max(0, 1 - ((z + 3.3) / 3.5) ^ 2)) + ab
				return Vector3.new(math.cos(w) * r, -math.sin(w) * r, z)
			end
			for _, s in { -1, 1 } do
				local spiegel = Vector3.new(s, 1, 1)
				t.ei("Schlund", Vector3.new(0.5, 1.25, 3.4), CFrame.new(haut(-4.1, 0.5, -0.12) * spiegel) * CFrame.Angles(0, -0.2 * s, 0) * CFrame.Angles(0, 0, -0.5 * s), rgb(150, 20, 28))
				local zaehne = if t.guete >= 3 then 5 else 3
				for i = 1, zaehne do
					local z = -5.55 + (i - 0.5) * 2.9 / zaehne
					for _, o in { 0.18, 0.84 } do -- obere und untere Zahnreihe, beide zeigen in den Schlund
						local p = haut(z, o, 0.1) * spiegel
						local mitte = haut(z, 0.51, 0.16) * spiegel
						t.kegel("Zahn", 0.52, 0.62, CFrame.lookAt(p, mitte) * NACH_VORN, rgb(255, 255, 250))
					end
				end
				t.ei("Auge", Vector3.new(0.5, 0.95, 1.15), CFrame.new(haut(-3.55, -0.42, -0.06) * spiegel) * CFrame.Angles(0, 0, 0.42 * s), rgb(255, 244, 214), NEON)
				t.ei("Pupille", Vector3.new(0.4, 0.46, 0.46), CFrame.new(haut(-3.75, -0.36, 0.1) * spiegel), SCHWARZ)
			end
			if t.guete >= 3 then t.rohr("Leuchtring", 3.3, 0.24, 2.2, rgb(255, 70, 50), NEON) end
		end },
	-- Tarnkappe: schwarz und kantig, mit Flügeln, schmalem rotem Blick und kaum Flamme
	tarn = { mass = 1.25, lang = 8.2, dick = 2.2, heck = 3.4, rollen = 0, farbe = rgb(30, 32, 40), glut = { rgb(128, 84, 220), rgb(226, 206, 255) }, spur = { 0.6, 1.1, rgb(110, 104, 130), 0.72 },
		flug = { 0.14, 130, 1.6 }, warnung = 2.4, ziel = WARNROT, bauen = function(t: any)
			local nacht = rgb(34, 37, 46)
			t.kasten("Rumpf", Vector3.new(0.95, 0.95, 4.4), CFrame.new(0, 0, 0.4) * CFrame.Angles(0, 0, math.pi / 4), nacht)
			t.nase("Nase", 1.3, 2.4, -2.9, nacht)
			for _, w in { 1.72, -1.72 } do t.flossen(1, "Fluegel", 2.5, 3.6, 0.14, 0.75, 0.3, rgb(26, 28, 36), w) end
			t.flamme(0.62, 1.9, 2.75, rgb(128, 84, 220), rgb(226, 206, 255), 0.45)
			if t.guete < 2 then return end
			for _, w in { 0.62, -0.62 } do t.flossen(1, "Leitwerk", 1.15, 1.3, 0.12, 1.9, 0.35, rgb(26, 28, 36), w) end
			t.kasten("Blick", Vector3.new(0.78, 0.1, 0.3), CFrame.new(0, 0.42, -2.5) * CFrame.Angles(-0.26, 0, 0), rgb(255, 40, 50), NEON)
			t.kasten("Duese", Vector3.new(1.05, 0.55, 0.5), CFrame.new(0, 0, 2.7), SCHWARZ, METALL)
		end },
	-- Inferno: glühende Nase, Flammenmuster auf dem Rumpf, brennt schon im Flug
	inferno = { mass = 1.2, lang = 9, dick = 2.5, heck = 4.2, rollen = 0.8, farbe = rgb(255, 98, 26), glut = { rgb(255, 84, 20), rgb(255, 214, 110) }, spur = { 1.8, 3, rgb(84, 74, 70), 0.3 }, rauch = rgb(72, 62, 58),
		flug = { 0.7, 280, 0.8 }, warnung = 3.6, ziel = rgb(255, 120, 30), bauen = function(t: any)
			t.rohr("Rumpf", 1.5, 4.8, 0.8, rgb(48, 34, 36))
			t.ei("Nase", Vector3.new(1.54, 1.54, 3.6), CFrame.new(0, 0, -1.7), rgb(255, 98, 26), NEON)
			t.flossen(if t.guete >= 2 then 4 else 2, "Flosse", 1.25, 2, 0.16, 2.3, 0.65, rgb(214, 44, 22), math.pi / 4)
			t.flamme(1.5, 5, 3.45, rgb(255, 84, 20), rgb(255, 214, 110))
			t.rohr("Glutring", 1.57, 0.3, 2.2, rgb(255, 130, 30), NEON)
			if t.guete < 2 then return end
			for i = 1, 6 do -- züngelndes Muster: flache Kegel, die von der Nase nach hinten über den Rumpf laufen
				local lang = if i % 2 == 0 then 2.6 else 1.8
				local p = t.kasten("Flammenmuster", Vector3.new(0.86, lang, 0.22), CFrame.Angles(0, 0, i * math.pi / 3) * CFrame.new(0, 0.7, -0.9 + lang / 2) * NACH_HINTEN, rgb(255, 138, 30), NEON)
				Form.netz(p, "kegel")
			end
			t.nase("Duese", 1.5, 1, 3.1, SCHWARZ, METALL)
		end },
	-- Magnet: gelb-schwarz mit rotem Hufeisen, zwischen den Polen zuckt es
	magnet = { mass = 1.25, lang = 8.4, dick = 2.6, heck = 3.9, rollen = 1.3, farbe = rgb(250, 200, 46), glut = { rgb(178, 92, 255), rgb(246, 226, 255) }, spur = { 1.2, 2.4, rgb(214, 190, 246), 0.5 },
		flug = { 0.45, 230, 1.2 }, warnung = 3.4, ziel = GELB, bauen = function(t: any)
			local rot, silber = rgb(226, 40, 46), rgb(226, 232, 240)
			t.rohr("Rumpf", 1.15, 3.8, 0.9, rgb(250, 200, 46))
			t.kasten("Hufeisen", Vector3.new(2.3, 0.72, 0.8), CFrame.new(0, 0, -1.3), rot)
			for _, s in { -1, 1 } do
				t.kasten("Hufeisen", Vector3.new(0.72, 0.72, 1.5), CFrame.new(0.79 * s, 0, -2.4), rot)
				t.kasten("Pol", Vector3.new(0.74, 0.74, 0.6), CFrame.new(0.79 * s, 0, -3.4), silber, METALL)
			end
			t.flossen(3, "Flosse", 0.95, 1.4, 0.14, 2.1, 0.5, rot)
			t.flamme(0.95, 2.8, 3.1, rgb(178, 92, 255), rgb(246, 226, 255))
			if t.guete < 2 then return end
			t.rohr("Streifen", 1.2, 0.36, 0.1, SCHWARZ)
			t.rohr("Streifen", 1.2, 0.36, 1.1, SCHWARZ)
			t.nase("Duese", 1.1, 0.8, 2.85, SCHWARZ, METALL)
			t.kasten("Zucken", Vector3.new(0.95, 0.12, 0.12), CFrame.new(0, 0, -3.45), rgb(206, 150, 255), NEON)
		end },
	-- Heuler: acht kleine rot-weiße Pfeif-Raketen, wie eine Batterie Silvesterraketen. Sie drehen sich schnell, darum das Schaufelrad an der Spitze
	heuler = { mass = 1.3, lang = 4.6, dick = 1.7, heck = 1.3, rollen = 13, farbe = rgb(228, 46, 46), glut = { rgb(255, 176, 46), rgb(255, 246, 206) }, spur = { 0.5, 1.7, rgb(244, 238, 228), 0.35 }, klein = true,
		warnung = 2.6, ziel = WARNROT, bauen = function(t: any)
			local rot = rgb(228, 46, 46)
			t.rohr("Rumpf", 0.56, 1.7, 0.1, rgb(246, 242, 234))
			t.nase("Nase", 0.6, 0.95, -1.2, GELB)
			t.flamme(0.44, 1.5, 0.98, rgb(255, 176, 46), rgb(255, 246, 206))
			t.kreuz("Leitwerk", 1.45, 0.62, 0.1, 0.72, rot)
			if t.guete < 2 then return end
			t.rohr("Streifen", 0.61, 0.32, -0.36, rot)
			if t.guete >= 3 then t.kasten("Schaufelrad", Vector3.new(1.15, 0.2, 0.07), CFrame.new(0, 0, -1.55), rgb(214, 220, 230), METALL) end
		end },
	-- Bohrer: Stahlbohrkopf mit Schneiden, die sich um den Kegel winden, dahinter ein glühender Ring. Die ganze Rakete dreht sich in den Schild hinein
	bohrer = { mass = 1.2, lang = 9.6, dick = 2.7, heck = 4, rollen = 7, farbe = rgb(206, 92, 34), glut = { rgb(255, 150, 60), rgb(255, 240, 200) }, spur = { 1.3, 2.6, rgb(214, 204, 194), 0.4 }, rauch = rgb(150, 142, 136),
		flug = { 0.65, 270, 1.05 }, warnung = 3.6, ziel = WARNROT, bauen = function(t: any)
			local stahl, orange = rgb(150, 158, 172), rgb(206, 92, 34)
			t.rohr("Rumpf", 1.3, 4.2, 0.7, rgb(52, 56, 66))
			t.nase("Bohrkopf", 1.9, 2.7, -2.65, stahl, METALL)
			t.rohr("Glutring", 1.96, 0.3, -1.25, rgb(255, 120, 34), NEON)
			t.flossen(3, "Flosse", 1.1, 1.7, 0.17, 2, 0.55, orange)
			t.flamme(1.15, 3.4, 3.25, rgb(255, 150, 60), rgb(255, 240, 200))
			-- Schneiden: eine Wendel aus kantigen Zähnen von der Spitze bis zum Ring
			local n = if t.guete >= 3 then 14 elseif t.guete == 2 then 9 else 4
			for i = 1, n do
				local x = (i - 0.5) / n -- 0 an der Spitze, 1 am Ring
				local r = 0.95 * x
				t.kasten("Schneide", Vector3.new(0.2, 0.34, 0.5), CFrame.Angles(0, 0, x * 13) * CFrame.new(0, r + 0.05, -4 + 2.7 * x) * CFrame.Angles(0.34, 0.75, 0), rgb(222, 228, 238), METALL)
			end
			if t.guete < 2 then return end
			t.nase("Duese", 1.3, 0.9, 3, SCHWARZ, METALL)
			t.rohr("Kragen", 1.62, 0.5, -0.86, rgb(70, 76, 88), METALL)
			t.rohr("Warnring", 1.36, 0.34, 0.5, GELB)
			if t.guete < 3 then return end
			t.rohr("Warnring", 1.36, 0.34, 1.2, GELB)
			for i = 0, 3 do t.kasten("Strebe", Vector3.new(0.22, 0.2, 1.5), CFrame.Angles(0, 0, math.pi / 4 + i * math.pi / 2) * CFrame.new(0, 0.7, 0.1), orange) end
		end },
	-- Nebelwerfer: bauchiger Kessel mit Totenkopf-Maske aus zwei Filtern, rundum Düsen, aus denen es schon im Flug qualmt
	nebel = { mass = 1.2, lang = 7.6, dick = 2.9, heck = 3.3, rollen = 0.9, farbe = rgb(96, 122, 118), glut = { rgb(196, 226, 214), rgb(246, 255, 250) }, spur = { 2.2, 3.4, rgb(206, 214, 210), 0.3 }, rauch = rgb(192, 200, 196),
		flug = { 0.45, 230, 0.95 }, warnung = 3.4, ziel = rgb(206, 220, 214), bauen = function(t: any)
			local kessel, dunkel = rgb(96, 122, 118), rgb(44, 54, 56)
			t.ei("Kessel", Vector3.new(2.1, 2.1, 3.5), CFrame.new(0, 0, -0.75), kessel)
			t.rohr("Rumpf", 1.35, 2, 1.5, dunkel)
			t.rohr("Band", 2.16, 0.34, -0.9, rgb(226, 232, 228))
			t.flossen(if t.guete >= 2 then 4 else 2, "Flosse", 1, 1.4, 0.15, 1.8, 0.55, rgb(196, 52, 40), math.pi / 4)
			t.flamme(1, 2.95, 2.65, rgb(196, 226, 214), rgb(246, 255, 250), 0.45)
			if t.guete < 2 then return end
			t.nase("Duese", 1.25, 0.8, 2.55, SCHWARZ, METALL)
			-- Gasmaske: zwei dunkle Augen und zwei Filterdosen
			for _, s in { -1, 1 } do
				t.ei("Auge", Vector3.new(0.55, 0.62, 0.5), CFrame.new(0.42 * s, 0.42, -2.12), SCHWARZ)
				t.rohr("Filter", 0.62, 0.7, -2.55, rgb(70, 80, 82), METALL, 0.36 * s, -0.42)
				if t.guete >= 3 then t.rohr("Filterrand", 0.68, 0.14, -2.86, rgb(196, 52, 40), nil, 0.36 * s, -0.42) end
			end
			for i = 1, if t.guete >= 3 then 6 else 4 do -- Rauchdüsen
				local w = i * 2 * math.pi / (if t.guete >= 3 then 6 else 4)
				t.kegel("Rauchduese", 0.44, 0.5, CFrame.Angles(0, 0, w) * CFrame.new(0, 1, 0.15) * CFrame.Angles(0.5, 0, 0), dunkel, METALL)
			end
		end },
	-- Zwilling: zwei Sprengköpfe hintereinander, jeder mit einem Kranz aus Stahldornen
	doppel = { mass = 1.2, lang = 9.2, dick = 2.6, heck = 4, rollen = 1.6, farbe = rgb(152, 26, 32), glut = { rgb(255, 92, 40), rgb(255, 226, 170) }, spur = { 1.5, 2.8, rgb(120, 110, 108), 0.35 }, rauch = rgb(96, 88, 86),
		flug = { 0.6, 270, 0.9 }, warnung = 3.6, ziel = WARNROT, bauen = function(t: any)
			local rot, stahl = rgb(152, 26, 32), rgb(60, 64, 76)
			t.rohr("Rumpf", 1.1, 3.6, 1, stahl)
			t.nase("Vorderkopf", 1.3, 1.9, -3.05, rot)
			t.nase("Hinterkopf", 1.8, 1.9, -0.95, rot)
			t.rohr("Hals", 0.8, 1.2, -1.75, rgb(255, 92, 40), NEON)
			t.flossen(if t.guete >= 2 then 4 else 2, "Flosse", 0.98, 2, 0.17, 2, 0.45, rot)
			t.flamme(1.05, 3.4, 3.2, rgb(255, 92, 40), rgb(255, 226, 170))
			if t.guete < 2 then return end
			t.rohr("Kragen", 1.34, 0.24, -2, rgb(196, 202, 214), METALL)
			t.rohr("Kragen", 1.84, 0.28, 0.12, rgb(196, 202, 214), METALL)
			t.nase("Duese", 1.15, 0.9, 2.95, SCHWARZ, METALL)
			for ring = 1, 2 do
				local n = if t.guete >= 3 then 6 else 4
				for i = 1, n do
					t.kegel("Dorn", 0.3, 0.8, CFrame.Angles(0, 0, i * 2 * math.pi / n) * CFrame.new(0, if ring == 1 then 0.66 else 0.9, if ring == 1 then -2.25 else -0.15) * CFrame.Angles(-0.95, 0, 0), rgb(206, 212, 224), METALL)
				end
			end
			if t.guete >= 3 then t.rohr("Leuchtring", 1.16, 0.16, 1.5, rgb(255, 70, 50), NEON) end
		end },
	-- ---------- Die vier aus shared/RkWaren.luau. t.lv = Ausbau (1 bis 3): Jede Stufe sieht man der Rakete an ----------
	-- Streurakete: schlanker Sprengkopf mit vier Klingen, fliegt zu fünft als Bündel, das sich auffächert. Je Stufe ein Kranz Kugeln mehr
	streu = { mass = 1.15, lang = 5.6, dick = 1.9, heck = 2, rollen = 6, farbe = rgb(232, 140, 40), glut = { rgb(255, 176, 60), rgb(255, 244, 200) }, spur = { 1.1, 2.4, rgb(220, 208, 190), 0.35 }, faden = { 0.36, 2.4 },
		flug = { 0.45, 200, 1.25 }, warnung = 3, ziel = WARNROT, bauen = function(t: any)
			local farbe = rgb(232, 140, 40)
			t.rohr("Rumpf", 0.8, 2.3, 0.3, rgb(74, 80, 94))
			t.nase("Nase", 0.84, 1.4, -1.5, farbe)
			t.flamme(0.66, 2, 1.75, rgb(255, 176, 60), rgb(255, 244, 200))
			t.kreuz("Klinge", 1.7, 0.9, 0.1, 0.95, farbe)
			for i = 1, t.lv do
				t.rohr("Stufenring", 0.88, 0.2, -0.5 + i * 0.42, if i == 3 then rgb(255, 230, 150) else GELB, if i == 3 then NEON else METALL)
				if t.guete >= 2 then for k = 0, 3 do
					local w = k * math.pi / 2 + i * 0.4
					t.ei("Kugel", Vector3.new(0.3, 0.3, 0.3), CFrame.new(math.cos(w) * 0.5, math.sin(w) * 0.5, -0.5 + i * 0.42), rgb(196, 202, 214), METALL)
				end end
			end
		end },
	-- Bunkerbrecher: Keil aus blankem Stahl auf kurzem dickem Rumpf, wie ein fliegender Meißel. Je Stufe eine Panzerplatte mehr am Hals
	bunker = { mass = 1.2, lang = 9.4, dick = 3, heck = 4, rollen = 0.4, farbe = rgb(116, 104, 88), glut = { rgb(255, 130, 50), rgb(255, 236, 190) }, spur = { 1.6, 2.8, rgb(176, 168, 158), 0.35 }, rauch = rgb(132, 124, 116),
		flug = { 0.75, 280, 0.8 }, warnung = 3.8, ziel = WARNROT, bauen = function(t: any)
			local stahl, erde = rgb(190, 196, 208), rgb(116, 104, 88)
			t.rohr("Rumpf", 1.7, 3.6, 1, erde)
			t.kasten("Meissel", Vector3.new(0.5, 2.1, 2.4), CFrame.new(0, 0, -2.2), stahl, METALL)
			t.kasten("Meissel", Vector3.new(2.1, 0.5, 2.4), CFrame.new(0, 0, -2.2), stahl, METALL)
			t.nase("Spitze", 1.3, 1.6, -3, rgb(226, 230, 238), METALL)
			t.flossen(4, "Flosse", 1.2, 1.6, 0.28, 2.1, 0.4, rgb(196, 60, 40), math.pi / 4)
			t.flamme(1.35, 3.2, 3.3, rgb(255, 130, 50), rgb(255, 236, 190))
			for i = 1, t.lv do t.rohr("Panzerring", 1.8 + i * 0.12, 0.36, -0.75 + i * 0.5, if i == 3 then GELB else rgb(84, 88, 100), METALL) end
			if t.guete < 2 then return end
			t.nase("Duese", 1.5, 0.8, 3, SCHWARZ, METALL)
			for i = 0, 3 do t.kasten("Niet", Vector3.new(0.24, 0.24, 0.24), CFrame.Angles(0, 0, i * math.pi / 2) * CFrame.new(0, 0.88, 1.7), stahl, METALL) end
		end },
	-- Störrakete: dünner Mast voller Antennen mit violettem Kern. Je Stufe ein Antennenkranz mehr
	stoerung = { mass = 1.2, lang = 7.8, dick = 2.8, heck = 3.1, rollen = 2.2, farbe = rgb(150, 96, 214), glut = { rgb(190, 120, 255), rgb(244, 230, 255) }, spur = { 1.2, 2.4, rgb(206, 190, 230), 0.4 },
		flug = { 0.5, 230, 1.15 }, warnung = 3.4, ziel = rgb(196, 140, 255), bauen = function(t: any)
			local lila = rgb(150, 96, 214)
			t.rohr("Rumpf", 1, 3.6, 0.9, rgb(58, 60, 76))
			t.ei("Kern", Vector3.new(1.5, 1.5, 1.7), CFrame.new(0, 0, -1.5), rgb(196, 140, 255), NEON)
			t.nase("Nase", 0.7, 1.4, -2.9, rgb(206, 212, 224), METALL)
			t.flossen(3, "Flosse", 0.9, 1.4, 0.14, 1.9, 0.5, lila)
			t.flamme(0.9, 2.6, 2.7, rgb(190, 120, 255), rgb(244, 230, 255))
			for i = 1, t.lv do
				t.rohr("Kranz", 1.2, 0.16, -0.9 + i * 0.6, lila, METALL)
				local n = if t.guete >= 2 then 4 else 2
				for k = 0, n - 1 do
					t.kasten("Antenne", Vector3.new(0.1, 1, 0.1), CFrame.Angles(0, 0, k * 2 * math.pi / n + i * 0.5) * CFrame.new(0, 0.9, -0.9 + i * 0.6) * CFrame.Angles(-0.35, 0, 0), rgb(206, 212, 224), METALL)
				end
			end
		end },
	-- Koloss: ein fliegendes Hochhaus. Vier Triebwerke, Rippen, ein Kranz aus Stacheln vorn. Je Stufe ein leuchtender Gürtel
	koloss = { mass = 1.15, lang = 17, dick = 5.6, heck = 8.8, rollen = 0.1, farbe = rgb(48, 50, 62), glut = FEUER_GLUT, spur = { 4.6, 5, rgb(150, 144, 140), 0.25 }, rauch = rgb(96, 92, 92),
		flug = { 1, 460, 0.5 }, warnung = 9, ziel = WARNROT, bauen = function(t: any)
			local dunkel, rot = rgb(48, 50, 62), rgb(214, 48, 40)
			t.rohr("Rumpf", 4, 10, 1.4, dunkel)
			t.nase("Nase", 4, 5, -6, rot)
			t.rohr("Kragen", 4.4, 0.9, -3.4, rgb(150, 156, 170), METALL)
			t.flossen(4, "Flosse", 1.4, 4, 0.36, 4.6, 1.8, rot, math.pi / 4)
			for i = 0, if t.guete < 2 then 0 else 3 do -- auf „Niedrig“ ein großes Triebwerk statt vier
				local w = i * math.pi / 2
				local ab, dick = if t.guete < 2 then 0 else 1.15, if t.guete < 2 then 1.7 else 1
				local x, y = math.cos(w) * ab, math.sin(w) * ab
				t.rohr("Triebwerk", 1.8 * dick, 1.6, 6.9, SCHWARZ, METALL, x, y)
				t.kegel("Flamme", 1.5 * dick, 5.6, CFrame.new(x, y, 10.4) * NACH_HINTEN, FEUER_GLUT[1], NEON, 0.2)
			end
			for i = 1, 3 do t.rohr("Guertel", 4.9, 0.8, -2 + i * 1.9, if i <= t.lv then GELB else rgb(84, 88, 104), if i <= t.lv then NEON else METALL) end
			if t.guete < 2 then return end
			for i = 0, 7 do
				local dreh = CFrame.Angles(0, 0, i * math.pi / 4)
				t.kegel("Stachel", 0.7, 1.5, dreh * CFrame.new(0, 2.1, -4.3) * CFrame.Angles(-0.9, 0, 0), rgb(206, 212, 224), METALL)
				if i % 2 == 0 and t.guete >= 3 then t.kasten("Rippe", Vector3.new(0.3, 0.3, 8), dreh * CFrame.new(0, 2.05, 1.8), rgb(84, 88, 104), METALL) end
			end
		end },
}
RB.ART = ART
local function artVon(nr: number): Art
	local Rk = RD.RAKETEN[nr]
	return ART[if Rk then Rk.id else "spatz"] or ART.spatz
end

local function ordner(): Instance
	local o = workspace:FindFirstChild("Raketen")
	if not o then
		o = Instance.new("Folder")
		o.Name = "Raketen"
		o.Parent = workspace
	end
	return o :: Instance
end

-- ---------- Vorlagen ----------
local vorlagen: { [string]: Part } = {}
RB.gebaut = 0 -- so viele Vorlagen entstanden (für die Prüfungen: eine Salve baut nur eine)
local function vorlage(nr: number, guete: number, lv: number?): Part
	local Rk = RD.RAKETEN[nr]
	local kurz = (if Rk and ART[Rk.id] then Rk.id else "spatz") .. guete .. (if lv and lv > 1 then "/" .. lv else "")
	local fertig = vorlagen[kurz]
	if fertig then return fertig end
	local a = artVon(nr)
	-- Der unsichtbare Trefferkasten trägt alles: Bewegt wird nur er, die Teile hängen fest daran
	local w = Instance.new("Part")
	w.Name = "Rakete"
	w.Anchored = true
	w.CanCollide, w.CanTouch, w.CastShadow = false, false, false
	w.Transparency = 1
	w.Material = METALL
	w.Color = a.farbe
	w.Size = Vector3.new(a.dick, a.dick, a.lang)
	w.CFrame = CFrame.new()
	local t = werkzeug(w, a.mass, guete)
	t.lv = math.clamp(lv or 1, 1, 3)
	a.bauen(t)
	local heck = Instance.new("Attachment")
	heck.Name = "Heck"
	heck.CFrame = CFrame.new(0, 0, a.heck) * NACH_HINTEN
	heck.Parent = w
	local gross = a.dick / 2
	-- Rauchspur: ein Band am Himmel, das breiter wird und verblasst. Große Raketen ziehen dazu eine breite Rauchfahne: Das Rauchbild, über die ganze
	-- Länge gezogen, hat weiche Ränder. Gleich hinter der Düse ist es noch durchsichtig – dort füllt das schmale Band die Lücke
	local sp = a.spur
	if sp then
		local mal = if guete >= 3 then 1 elseif guete == 2 then 0.75 else 0.5
		local function band(name: string, breit: number, sek: number): Trail
			local tr = Instance.new("Trail")
			tr.Name = name
			for i, s in { -1, 1 } do
				local p = Instance.new("Attachment")
				p.Name = name .. i
				p.Position = Vector3.new(breit / 2 * s, 0, a.heck)
				p.Parent = w
				if i == 1 then tr.Attachment0 = p else tr.Attachment1 = p end
			end
			tr.FaceCamera = true
			tr.Lifetime = sek * mal
			tr.MinLength = 1.2
			-- nur gleich hinter der Düse glüht er, danach ist er Rauch
			tr.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, a.glut[1]:Lerp(sp[3], 0.3)), ColorSequenceKeypoint.new(0.09, sp[3]:Lerp(a.glut[1], 0.12)), ColorSequenceKeypoint.new(1, sp[3]) })
			tr.Transparency = W.zahl(sp[4], sp[4] + 0.12, 0.8, 1)
			tr.WidthScale = W.zahl(0.55, 1, 1.7, 2.4)
			tr.LightEmission = 0.15
			tr.LightInfluence = 0.6
			tr.Parent = w
			return tr
		end
		if sp[1] >= 1 and guete >= 2 then
			local f = band("Fahne", sp[1] * 2.6, math.min(6.5, sp[2] * 2.5)) -- steht lange am Himmel und verweht langsam
			f.Texture = W.RAUCH
			f.TextureMode = Enum.TextureMode.Stretch
			f.Transparency = W.zahl(0.05, 0.1, 0.3, 0.62, 1)
			f.WidthScale = W.zahl(0.7, 1, 1.5, 2.1, 2.8)
			f.LightEmission = 0
			local s = band("Spur", sp[1] * 0.5, math.min(sp[2], 1.2))
			s.LightEmission = 0.5
		else
			band("Spur", sp[1], sp[2])
		end
		-- Streurakete: nach der Trennung zieht jeder Sprengkopf seinen eigenen dünnen Faden
		if a.faden then
			local d = band("Faden", a.faden[1], a.faden[2])
			d.WidthScale = W.zahl(1, 1, 1.5, 2)
			d.Transparency = W.zahl(0.1, 0.2, 0.55, 1)
			d.LightEmission = 0.4
			d.Enabled = false
		end
	end
	if guete >= 2 then
		if a.rauch then
			local r = W.strahler(heck, "Rauch", W.RAUCH, 1.9, 4, 12, W.zahl(0.9 * gross, 2.3 * gross, 3.6 * gross), W.zahl(0.3, 0.55, 1), a.rauch, 0)
			r.Rate = if guete >= 3 then 24 else 12
			r.RotSpeed = NumberRange.new(-50, 50)
			r.Enabled = true
		end
		local g = W.strahler(heck, "Glut", W.SCHEIN, 0.4, 14, 14, W.zahl(0.5 * gross, 0.12), W.zahl(0, 0.3, 1), a.glut[1], 1)
		g.Color = ColorSequence.new(a.glut[2], a.glut[1])
		g.Rate = if a.klein then 12 elseif guete >= 3 then 34 else 16
		g.Enabled = true
	end
	if guete >= 3 and not a.klein then
		-- Ein mitfliegendes Licht lässt die Grafik seine ganze Bahn entlang neu rechnen: nur auf „Hoch“, und nie für eine Salve
		local l = Instance.new("PointLight")
		l.Name = "Licht"
		l.Color = a.glut[1]
		l.Range = math.min(10 + a.lang, 24)
		l.Brightness = 2
		l.Shadows = false
		l.Parent = heck -- an der Düse, sonst strahlt es den eigenen Rumpf an
		if a == ART.inferno then
			local b = W.strahler(w, "Brand", W.FEUER, 0.5, 3, 180, W.zahl(1.2, 2, 0.4), W.zahl(0.2, 0.5, 1), rgb(255, 150, 60), 0.9)
			b.Rate = 26
			b.Enabled = true
		elseif a == ART.emp or a == ART.magnet then
			local b = W.strahler(w, "Knistern", W.SCHEIN, 0.18, 26, 180, W.zahl(0.36, 0.06), W.zahl(0, 0.2, 1), a.glut[2], 1)
			W.striche(b, 2.4)
			b.Color = ColorSequence.new(a.glut[2], a.glut[1])
			b.Rate = 22
			b.Enabled = true
		end
	end
	vorlagen[kurz] = w
	RB.gebaut += 1
	return w
end

-- Eine stehende Rakete ohne Feuer und Rauch: für den Startschacht und das Raketenlager (Basenbild.luau). Bewegt wird das zurückgegebene Teil, der Rest
-- hängt daran. mal: verkleinert und ausgeschaltet – im Lager liegen sie etwas kleiner, damit mehr hineinpassen, und nichts an ihnen leuchtet
local schau: { [string]: Part } = {}
function RB.modell(nr: number, guete: number, mal: number?): Part
	local g = mal or 1
	local kurz = nr .. "/" .. guete .. "/" .. g
	local w = schau[kurz]
	if not w then
		w = vorlage(nr, guete):Clone()
		for _, t in w:GetDescendants() do
			if t:IsA("ParticleEmitter") or t:IsA("Trail") or t:IsA("Light") or t:IsA("Attachment") or t.Name == "Flamme" then t:Destroy() end
		end
		w.CanQuery = false
		w.Size *= g
		for _, t in w:GetChildren() do
			local halt = t:FindFirstChildOfClass("Weld")
			if g ~= 1 and t:IsA("BasePart") and t.Material == NEON then
				t.Material = GLATT
				t.Color = t.Color:Lerp(SCHWARZ, 0.25)
			end
			if g ~= 1 and t:IsA("BasePart") and halt then
				t.Size *= g
				halt.C0 = CFrame.new(halt.C0.Position * g) * halt.C0.Rotation
				t.CFrame = halt.C0
				local n = t:FindFirstChildOfClass("SpecialMesh")
				if n and n.MeshType == Enum.MeshType.FileMesh then n.Scale *= g end
			end
		end
		schau[kurz] = w
	end
	return w:Clone()
end
-- Wo steht die i-te Rakete einer Salve im Schacht? Eine allein in der Mitte, sechs oder acht kleine im Kreis; kurze stehen auf dem Hebetisch weiter oben
function RB.platz(nr: number, i: number): Vector3
	local n = RD.RAKETEN[nr].k or 1
	local hoch = math.clamp(8.6 - artVon(nr).lang, 0, 3.2)
	if hoch < 0.5 then hoch = 0 end
	if n < 2 then return Vector3.new(0, hoch, 0) end
	local w, r = i * 2 * math.pi / n, if n > 6 then 2.7 else 2.5
	return Vector3.new(math.cos(w) * r, hoch, math.sin(w) * r)
end

-- Bild für das Basis-Menü: die Rakete schräg nach oben, ohne Rauch. Gibt zurück, wohin die Kamera schaut (wie PerkBild)
function RB.zeichnen(eltern: Instance, nr: number, lv: number?): any
	local w = vorlage(nr, math.max(2, Leistung.stufe), lv):Clone()
	local dreh = CFrame.lookAt(Vector3.zero, Vector3.new(-0.8, 0.56, -0.3))
	local m = Instance.new("Model")
	m.Name = "Rakete"
	local vorn, hinten = 0, 0 -- wie weit reicht das Modell längs? Danach richtet sich der Abstand der Kamera
	for _, t in w:GetChildren() do
		if t:IsA("BasePart") then
			local halt = t:FindFirstChildOfClass("Weld")
			local c = if halt then halt.C0 else CFrame.new()
			if halt then halt:Destroy() end
			local g = t.Size
			local halb = (math.abs(c.RightVector.Z) * g.X + math.abs(c.UpVector.Z) * g.Y + math.abs(c.LookVector.Z) * g.Z) / 2
			vorn = math.min(vorn, c.Position.Z - halb)
			hinten = math.max(hinten, c.Position.Z + halb)
			t.Anchored = true
			t.CFrame = dreh * c
			t.Parent = m
		end
	end
	w:Destroy()
	m.Parent = eltern
	return { mitte = (dreh * CFrame.new(0, 0, (vorn + hinten) / 2)).Position, weit = (hinten - vorn) * 0.45 / math.tan(math.rad(13)), winkel = 0, hoch = 0.6 }
end

-- ---------- Boden unter dem Ziel ----------
local kartenStrahl = RaycastParams.new()
kartenStrahl.FilterType = Enum.RaycastFilterType.Include
-- Was liegt am Zielpunkt oben? Auf dem Kern eines Teams schlägt die Rakete auf dem Dach ein, nicht unsichtbar darunter
local function oberkante(pos: Vector3): (Vector3, Color3?)
	local karte = workspace:FindFirstChild("Karte")
	if karte then
		kartenStrahl.FilterDescendantsInstances = { karte }
		local hit = workspace:Raycast(Vector3.new(pos.X, pos.Y + 34, pos.Z), Vector3.new(0, -40, 0), kartenStrahl)
		if hit then return hit.Position, hit.Instance.Color end
	end
	return pos, nil
end

-- ---------- Flugbahn ----------
local WEICH = 0.35 -- so lange vor und nach dem Umlenken wird die Ecke der Bahn rund gezogen
local function bahn(r: any, t: number): (Vector3, number)
	local pos, q = R.rkOrt(r.p0, r.p1, r.T, t, r.flach)
	local k = r.knick
	if math.abs(t - k.t) < WEICH then
		local s = (t - k.t + WEICH) / (2 * WEICH)
		pos = (k.a :: Vector3):Lerp(k.b, s):Lerp((k.b :: Vector3):Lerp(k.c, s), s)
	end
	local u = math.clamp(t / r.T, 0, 1)
	-- Am Start steht die Rakete auf ihrem Heck, am Ziel berührt die Spitze den Boden (gerechnet wird mit ihrer Mitte)
	local y = r.halb * math.max(0, 1 - (u * 9) ^ 2, (u - 0.93) / 0.07 * 0.75)
	y += RB.hebt(r.art) * math.max(0, 1 - (u * 9) ^ 2) -- der Strahl hat sie schon angehoben (Basenbild.luau: b.schub)
	if q > 0.8 then y += r.hub * ((q - 0.8) / 0.2) ^ 2 end
	if u < 0.16 then pos += r.platz * (1 - u / 0.16) end -- Salve: steht nebeneinander im Schacht, oben fliegen alle dieselbe Bahn
	if r.faden and q > RB.TRENN and q < 0.9 then
		-- fünf Köpfe, fünf Richtungen: Sie schwenken aus und finden bis kurz vor dem Ziel auf ihre Bahn zurück
		local a, w = RB.FAECHER * math.sin(math.pi * (q - RB.TRENN) / (0.9 - RB.TRENN)), r.i * 2 * math.pi / 5
		return pos + Vector3.new(math.cos(w) * a, y + math.sin(w) * a * 0.7, math.sin(w + 0.6) * a), q
	end
	if r.kreisen > 0 and q > 0 then
		local a, w = r.kreisen * math.sin(math.pi * q), t * 6.5 + r.i * 1.05
		return pos + Vector3.new(math.cos(w) * a, y + math.sin(w) * a, math.sin(w + 1) * a * 0.6), q
	end
	return pos + Vector3.new(0, y, 0), q
end

-- Gelenkte Raketen: Der Server schickt bis zu zehnmal je Sekunde, wohin der Zielpunkt gerade wandert. Hier zieht er weich nach.
local function nachfuehren(r: any, t: number, jetzt: number)
	local z = r.soll
	local dt = math.clamp(jetzt - (r.zogen or jetzt), 0, 0.1)
	r.zogen = jetzt
	local soll: Vector3 = z.p + z.v * math.min(0.25, jetzt - z.ab)
	local p: Vector3 = r.p1:Lerp(soll, 1 - math.exp(-11 * dt))
	r.p1 = p
	if t < r.knick.t + WEICH then r.knick.c = R.rkOrt(r.p0, p, r.T, r.knick.t + WEICH, r.flach) end
	-- Wie hoch liegt der Boden dort? Zählt erst kurz vor dem Ziel, und nur ab und zu (ein Strahl je Rakete und Zehntelsekunde)
	if t > r.T * 0.75 and jetzt > (r.hubAb or 0) then
		r.hubAb = jetzt + 0.1
		r.hubSoll = math.clamp(oberkante(p).Y - r.p0.Y, 0, 20)
	end
	if r.hubSoll then r.hub += (r.hubSoll - r.hub) * (1 - math.exp(-14 * dt)) end
end
-- e: Nachricht „rkZiel“ { salve, p = Zielpunkt der ersten, v = Tempo }
function RB.ziel(e: any)
	if e.salve == nil or typeof(e.p) ~= "Vector3" or typeof(e.v) ~= "Vector3" then return end
	local jetzt = os.clock()
	for _, r in RB.raketen do
		if r.salve == e.salve then
			local p = e.p + r.neben
			if r.feld then p = R.rkFeld(p, r.feld[1], r.feld[2]) end -- wie auf dem Server: Auch die Begleiter bleiben auf der Karte
			r.soll = { p = p, v = e.v, ab = jetzt }
		end
	end
end
-- Wo ist diese Rakete gerade zu sehen, und welcher Anteil ihres Bogens ist geflogen?
function RB.ort(r: any, t: number): (Vector3, number)
	return bahn(r, t)
end

-- ---------- Zielkreise ----------
-- Roter Kreis dort, wo gleich etwas einschlägt; der innere Ring zieht sich zusammen und ist im Augenblick des Einschlags in der Mitte.
-- Den gibt es auf jeder Grafik-Stufe: Er ist eine Warnung, keine Zierde.
local ziele: { any } = {}
RB.zielkreise = ziele
local function rund(f: GuiObject)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
end
local function scheibe(eltern: Instance, name: string, weit: number, strich: number, durch: number): (Frame, UIStroke)
	local f = Instance.new("Frame")
	f.Name = name
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(0.5, 0.5)
	f.Size = UDim2.fromScale(weit, weit)
	f.BackgroundTransparency = durch
	f.BorderSizePixel = 0
	f.Parent = eltern
	rund(f)
	local s = Instance.new("UIStroke")
	s.Thickness = strich
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = f
	return f, s
end
local function zielkreis(): any
	for _, z in ziele do
		if not z.r and z.teil.Parent then return z end
	end
	if #ziele >= RB.ZIELE then return nil end
	local p = W.teil("Zielkreis")
	p.Transparency = 1
	local g = Instance.new("SurfaceGui")
	g.Name = "Bild"
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 12
	g.LightInfluence = 0
	g.Brightness = 1.5
	g.ZOffset = 3
	g.Enabled = false
	g.Parent = p
	local grund, rand = scheibe(g, "Grund", 0.94, 7, 0.86)
	local innen, eng = scheibe(g, "Innen", 0.94, 5, 1)
	local striche: { Frame } = {}
	for i = 0, 3 do
		local f = Instance.new("Frame")
		f.Name = "Strich"
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		local w = i * math.pi / 2
		f.Position = UDim2.fromScale(0.5 + math.cos(w) * 0.4, 0.5 + math.sin(w) * 0.4)
		f.Size = if i % 2 == 0 then UDim2.fromScale(0.13, 0.018) else UDim2.fromScale(0.018, 0.13)
		f.BorderSizePixel = 0
		f.Parent = g
		table.insert(striche, f)
	end
	p.Parent = W.ordner()
	local z = { teil = p, gui = g, grund = grund, rand = rand, innen = innen, eng = eng, striche = striche, r = nil }
	table.insert(ziele, z)
	return z
end
local function zielWeg(r: any)
	local z = r.zielkreis
	if not z then return end
	r.zielkreis = nil
	z.r = nil
	z.gui.Enabled = false
end
local function zielBild(r: any, t: number)
	local a: Art = r.art
	local rest = r.T - t
	local warnung = if r.immer then r.T else a.warnung -- wer sie lenkt, sieht seinen Zielkreis den ganzen Flug
	if rest > warnung or rest < 0 then return end
	local z = r.zielkreis
	if not z then
		if r.ohneZiel then return end
		z = zielkreis()
		if not z then
			r.ohneZiel = true -- schon sechzehn am Boden: diese Rakete bekommt keinen mehr
			return
		end
		r.zielkreis = z
		z.r = r
		z.teil.CFrame = CFrame.new(r.p1.X, 0.34, r.p1.Z)
		z.grund.BackgroundColor3 = a.ziel
		z.rand.Color = a.ziel
		z.eng.Color = a.ziel:Lerp(rgb(255, 255, 255), 0.55)
		for _, f in z.striche do f.BackgroundColor3 = a.ziel end
		z.gui.Enabled = true
	end
	if r.soll then z.teil.CFrame = CFrame.new(r.p1.X, 0.34, r.p1.Z) end
	local x = 1 - rest / warnung -- 0 beim Erscheinen, 1 beim Einschlag
	local auf = math.min(1, (warnung - rest) / 0.3)
	local puls = 0.5 + 0.5 * math.sin(warnung * (9 * x + 13 * x * x)) -- blinkt immer schneller
	local d = r.weit * 2 * (1 + 0.35 * (1 - auf)) / 0.94
	z.teil.Size = Vector3.new(d, 0.05, d)
	local s = 0.94 * (1 - x) + 0.02
	z.innen.Size = UDim2.fromScale(s, s)
	z.grund.BackgroundTransparency = 1 - auf * (0.1 + 0.16 * x + 0.12 * puls)
	z.rand.Transparency = 1 - auf * (0.6 + 0.4 * puls)
	z.eng.Transparency = 1 - auf * 0.9
	for _, f in z.striche do f.BackgroundTransparency = 1 - auf * 0.85 end
end

-- ---------- Start am Silo ----------
-- Teilchen, die flach nach allen Seiten über den Boden jagen
local function ringsum(e: ParticleEmitter)
	e.Shape = Enum.ParticleEmitterShape.Cylinder
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Outward
	e.EmissionDirection = Enum.NormalId.Top
end
local startOrt = W.reihum(3, function(): Part
	local p = W.teil("Raketenstart")
	p.Transparency = 1
	p.Size = Vector3.new(9.6, 0.6, 9.6) -- so breit wie der Startschacht: Der Qualm quillt ringsum aus seinem Sockel
	-- Schießt aus den Öffnungen und rollt über den Boden davon. Bleibt flach (kein Ballen reicht über drei Studs, ein Roboter ist fünf hoch): Niemand kann sich
	-- darin verstecken, also darf er auf Niedrig dünner sein
	local q = W.strahler(p, "Startqualm", W.RAUCH, 2.3, 74, 2, W.zahl(1.5, 3.4, 4.3, 4.6), W.zahl(0.1, 0.3, 0.6, 1), rgb(206, 200, 192), 0)
	ringsum(q)
	q.Speed = NumberRange.new(34, 74)
	q.Drag = 2.5
	q.RotSpeed = NumberRange.new(-120, 120)
	q.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 206, 150)), ColorSequenceKeypoint.new(0.1, rgb(222, 214, 204)), ColorSequenceKeypoint.new(1, rgb(168, 162, 156)) })
	local f = W.strahler(p, "Startfeuer", W.FEUER, 0.45, 46, 4, W.zahl(1.6, 3, 0.8), W.zahl(0, 0.4, 1), rgb(255, 170, 80), 0.85)
	ringsum(f)
	f.Drag = 3
	local s = W.strahler(p, "Startfunken", W.SCHEIN, 0.9, 46, 62, W.zahl(0.4, 0.1), W.zahl(0, 0.1, 1), rgb(255, 255, 255), 1)
	W.striche(s, 2.2)
	s.Acceleration = Vector3.new(0, -50, 0)
	p.Parent = W.ordner()
	return p
end, W.da)
-- Dichter Rauchschweif: Die ersten Augenblicke hinterlässt jede große Rakete eine Säule aus dicken Ballen, die langsam verweht. Sie beginnt über der Luke
-- (gut zehn Studs hoch), am Boden nimmt sie niemandem die Sicht
local SAEULE_SEK, SAEULE_TAKT = 3.4, 0.1
local saeulenOrt = W.reihum(2, function(): Part
	local p = W.teil("Startsaeule")
	p.Transparency = 1
	local s = W.strahler(p, "Saeulenrauch", W.RAUCH, 5.2, 2.2, 180, W.zahl(2.6, 5, 7.4), W.zahl(0.06, 0.2, 0.5, 1), rgb(176, 170, 164), 0)
	s.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 196, 130)), ColorSequenceKeypoint.new(0.12, rgb(196, 186, 176)), ColorSequenceKeypoint.new(1, rgb(150, 146, 142)) })
	s.Acceleration = Vector3.new(1.1, 0.5, 0.3)
	s.RotSpeed = NumberRange.new(-26, 26)
	-- solange das Triebwerk voll brennt, stößt es Feuer nach unten aus
	local f = W.strahler(p, "Strahlfeuer", W.FEUER, 0.34, 34, 7, W.zahl(2, 3, 0.8), W.zahl(0, 0.25, 1), rgb(255, 196, 110), 0.9)
	f.EmissionDirection = Enum.NormalId.Bottom
	p.Parent = W.ordner()
	return p
end, W.da)
local function saeule(r: any, pos: Vector3, steigt: boolean)
	local f = math.clamp(r.art.dick / 2.6, 0.7, 1.9)
	local da = pos - (r.richtung or Vector3.yAxis) * (r.art.heck + 1) -- genau hinter der Düse, mitten im Schweif
	if da.Y - r.p0.Y < math.max(Rkknall.UEBER, 5 + 4.3 * f) then return end -- auch der dickste Ballen reicht nicht bis zu einem Roboter herunter
	local p = saeulenOrt()
	p.CFrame = CFrame.new(da)
	local s = p:FindFirstChild("Saeulenrauch") :: ParticleEmitter
	s.Size = W.zahl(3.4 * f, 6 * f, 8.6 * f)
	W.ausstossen(p, "Saeulenrauch", if steigt then 4 else 3)
	if steigt then W.ausstossen(p, "Strahlfeuer", 3) end
end
-- Vor dem Abheben, einmal je Salve: Servos klappen die Luke auf, Dampf zischt aus dem Sockel, dann zündet das Triebwerk
local function vorlauf(r: any, was: string)
	local a: Art = r.art
	if RB.amSchacht then RB.amSchacht(was, r) end
	local oben = r.p0 + Vector3.new(0, 9, 0)
	if was == "vor" then
		Ton.ton("rk_luke", if a.klein then 1.12 else 1, 0.7, oben, 150)
		Ton.ton("rk_dampf", 0.8 + math.random() * 0.15, 0.4, r.p0, 80)
	else
		Ton.ton("rk_zuendung", if a.klein then 1.35 else math.clamp(1.25 - a.dick * 0.12, 0.65, 1.05), if a.klein then 0.4 else 0.75, r.p0, 200)
		Effekte.blitzlicht(r.p0 + Vector3.new(0, 2, 0), a.glut[1], 16, 0.35)
		-- Feuer und Rauch schießen unten zur Seite heraus, in drei Schüben bis zum Abheben
		local p = startOrt()
		p.CFrame = CFrame.new(r.p0.X, 1, r.p0.Z)
		local mal = if a.klein then 0.6 else 1
		for i = 0, 2 do
			task.delay(i * 0.14, function()
				W.ausstossen(p, "Startqualm", 14 * mal)
				W.ausstossen(p, "Startfeuer", 7 * mal)
			end)
		end
	end
end
local function abheben(r: any)
	local a: Art = r.art
	local p = startOrt()
	p.CFrame = CFrame.new(r.p0.X, 1, r.p0.Z)
	local f = math.clamp(a.dick / 2.4, 0.6, 2)
	W.ausstossen(p, "Startqualm", if a.klein or a.faden then 5 else math.ceil(16 * f))
	W.ausstossen(p, "Startfeuer", if a.klein or a.faden then 3 else math.ceil(8 * f))
	W.ausstossen(p, "Startfunken", if a.klein or a.faden then 5 else math.ceil(16 * f))
	Effekte.blitzlicht(r.p0 + Vector3.new(0, 2, 0), a.glut[1], 20 * f, 0.5)
	if RB.amSchacht then RB.amSchacht("los", r) end
	if not a.klein or r.i == 0 then Effekte.ring(Vector3.new(r.p0.X, 0.8, r.p0.Z), rgb(255, 226, 190), 16 * f + 6, 0.5) end
	local cam = workspace.CurrentCamera
	local nah = if cam then math.clamp(1 - (cam.CFrame.Position - r.p0).Magnitude / (50 * f), 0, 1) else 0
	Effekte.beben = math.min(1, Effekte.beben + nah * nah * 0.35 * f)
	if r.i == 0 then Knallton.fernerAbschuss(r.p0, f) end -- von Weitem hört man nur ein dumpfes Wummern, und das später
	if a.klein then
		Ton.ton("rk_zisch", 0.92 + math.random() * 0.2, 0.55, r.p0, 200)
	else
		Ton.ton("rk_start", math.clamp(1.12 - f * 0.18, 0.7, 1.1), 0.8, r.p0, 240 + 60 * f)
		Ton.ton("rk_steigen", math.clamp(1.15 - f * 0.2, 0.7, 1.05), 0.7, r.p0 + Vector3.new(0, 20, 0), 260 + 60 * f) -- grollt noch lange nach, während sie im Himmel verschwindet
	end
	if a == ART.titan then
		-- Luftschutz-Sirene am Ziel: ab der ersten Sekunde der Aufnahme (vorher ist sie noch still), nach sechs Sekunden wird sie leiser
		local s = Ton.ton("rk_sirene", 1, 0.75, r.p1 + Vector3.new(0, 14, 0), 420, Ton.effekte) -- eigener Weg: Auch halb taub hört man sie
		if s then
			s.TimePosition = 1
			local laut = s.Volume
			task.delay(6, function()
				if s.Volume == laut then TweenService:Create(s, TweenInfo.new(1.6), { Volume = 0 }):Play() end
			end)
			task.delay(7.7, function()
				if s.Volume == 0 then s:Stop() end
			end)
		end
	end
end

-- ---------- Raketen ----------
-- e: Nachricht „rkStart“ des Servers. Gebaut wird erst, wenn sie abhebt – die Raketen einer Salve starten nacheinander, so verteilt sich die Arbeit
function RB.start(e: any)
	local Rk = RD.RAKETEN[e.art]
	if not Rk or e.id == nil or typeof(e.p0) ~= "Vector3" or typeof(e.p1) ~= "Vector3" then return end
	krieg = true
	local a = artVon(e.art)
	local T = math.max(0.5, tonumber(e.T) or 6)
	local r: any = {
		id = e.id, nr = e.art, kenn = Rk.id, lv = tonumber(e.lv), art = a, p0 = e.p0, p1 = e.p1, T = T, start = os.clock() - (tonumber(e.t) or 0), flach = tonumber(e.flach), tarn = e.tarn == true, nach = e.nach, von = e.von, salve = e.salve, feld = if type(e.feld) == "table" and typeof(e.feld[1]) == "Vector3" and typeof(e.feld[2]) == "Vector3" then e.feld else nil, neben = if typeof(e.neben) == "Vector3" then e.neben else Vector3.zero,
		i = tonumber(e.i) or 0, halb = a.lang / 2 - 0.6, kreisen = a.kreisen or 0, roll = math.random() * 6.28, bildAb = 0,
		vor = math.clamp(tonumber(e.vor) or 0, 0, 3), platz = RB.platz(e.art, tonumber(e.i) or 0),
		-- so weit reicht der Schaden an Robotern (der Server rechnet höchstens mit 300 Einheiten); beim Inferno das Feuer danach
		weit = (if a == ART.emp or Rk.fire or Rk.nebel then Rk.r else math.min(Rk.r, 300)) * E,
	}
	local oben = oberkante(e.p1)
	r.hub = math.clamp(oben.Y - e.p0.Y, 0, 20)
	r.faden = a.faden ~= nil
	local k = T * RD.FLUG.steig
	r.knick = { t = k, a = R.rkOrt(e.p0, e.p1, T, k - WEICH, r.flach), b = R.rkOrt(e.p0, e.p1, T, k, r.flach), c = R.rkOrt(e.p0, e.p1, T, k + WEICH, r.flach) }
	RB.weg(e.id) -- kommt dieselbe noch einmal (beim Beitritt nachgereicht), gilt die neue Nachricht
	RB.raketen[e.id] = r
end

local function flammeStellen(r: any, k: number)
	for _, f in r.flammen do
		f.netz.Scale = Vector3.new(f.mass.X, f.mass.Y * k, f.mass.Z)
		f.netz.Offset = Vector3.new(0, (k - 1) * f.lang / 2, 0) -- das breite Ende bleibt an der Düse
	end
end
local dabei, lichter = 0, 0 -- so viele Raketen sind gerade zu sehen, so viele davon tragen ein Licht
local function erscheinen(r: any, lage: CFrame)
	local w = vorlage(r.nr, if dabei >= RB.VIELE then 1 else math.clamp(Leistung.stufe, 1, 3), r.lv):Clone()
	w:SetAttribute("Rakete", r.id)
	w.CFrame = lage
	r.teil = w
	r.flammen = {}
	for _, k in w:GetChildren() do
		if k.Name == "Flamme" then
			local n = k:FindFirstChildOfClass("SpecialMesh")
			if n then table.insert(r.flammen, { netz = n, mass = n.Scale, lang = (k :: BasePart).Size.Y }) end
		elseif k.Name == "Zucken" then
			r.zucken = k:FindFirstChildOfClass("Weld")
		end
	end
	-- Streurakete: Bis zur Trennung ziehen alle fünf einen gemeinsamen Schweif
	if r.faden and r.i ~= 0 then
		for _, n in { "Fahne", "Spur" } do
			local b = w:FindFirstChild(n) :: Trail?
			if b then b.Enabled = false end
		end
	end
	if Leistung.stufe <= 1 then flammeStellen(r, RB.STEIGFLAMME) end
	local licht = w:FindFirstChild("Licht", true)
	if licht then
		if lichter >= RB.LICHTER then licht:Destroy() else
			lichter += 1
			r.leuchtet = true
		end
	end
	w.Parent = ordner()
	dabei += 1
	local f = r.art.flug
	if f and dabei <= 10 then
		local s, tempo, laut = Ton.anTeil("rk_flug", w, f[1], f[2], true, f[3])
		if s then r.brausen = { s = s, tempo = tempo, laut = laut, weit = nil, v = 0, um = 1 } end
	end
end
-- Das Brausen im Anflug: Kommt sie auf einen zu, klingt es höher, zieht sie vorbei, fällt es ab (Doppler). In den letzten zwei Sekunden schwillt es an
local function brausen(r: any, pos: Vector3, rest: number, jetzt: number)
	local b = r.brausen
	local cam = workspace.CurrentCamera
	if not cam then return end
	local weit = (cam.CFrame.Position - pos).Magnitude
	local dt = jetzt - (b.ab or jetzt)
	b.ab = jetzt
	if b.weit and dt > 0 and dt < 0.2 then b.v += ((b.weit - weit) / dt - b.v) * (1 - math.exp(-9 * dt)) end -- geglättet: Ruckler der Kamera sollen nicht jaulen
	b.weit = weit
	local um = Knallton.doppler(b.v)
	if math.abs(um - b.um) > 0.004 then
		b.um = um
		b.s.PlaybackSpeed = b.tempo * um
	end
	if rest < RB.ANSCHWELLEN then b.s.Volume = math.min(2.6, b.laut * (1 + 1.5 * math.clamp(1 - rest / RB.ANSCHWELLEN, 0, 1) ^ 2)) end
end
-- Rakete ist weg: Modell sofort, ihre Rauchspur verblasst noch am Himmel
local function verschwinden(r: any)
	zielWeg(r)
	local w: Part? = r.teil
	if not w then return end
	r.teil = nil
	dabei = math.max(0, dabei - 1)
	if r.leuchtet then lichter = math.max(0, lichter - 1) end
	for _, k in w:GetDescendants() do
		if k:IsA("ParticleEmitter") then k.Enabled = false end
	end
	for _, k in w:GetChildren() do
		if k:IsA("BasePart") or k:IsA("Light") or k:IsA("Sound") then k:Destroy() end
	end
	w.CanQuery = false
	w.Name = "Raketenspur"
	w:SetAttribute("Rakete", nil)
	local sp = r.art.spur
	Debris:AddItem(w, if sp and sp[1] >= 1 then 6.6 else 4.2) -- so lange braucht der Schweif zum Verwehen
end
function RB.weg(id: any)
	local r = RB.raketen[id]
	if r then
		RB.raketen[id] = nil
		verschwinden(r)
	end
end

local function flackern(r: any, jetzt: number, stark: number)
	for i, f in r.flammen do
		local k = stark * (0.88 + 0.13 * math.sin(jetzt * 61 + r.roll + i * 2.1)) * (0.92 + math.random() * 0.18)
		f.netz.Scale = Vector3.new(f.mass.X, f.mass.Y * k, f.mass.Z)
		f.netz.Offset = Vector3.new(0, (k - 1) * f.lang / 2, 0) -- das breite Ende bleibt an der Düse
	end
	local z = r.zucken
	if z then z.C0 = CFrame.new(0, 0, z.C0.Position.Z) * CFrame.Angles(0, (math.random() - 0.5) * 0.9, (math.random() - 0.5) * 0.9) end
end

-- Streurakete: Die Hülle springt auf, der Sprengkopf löst sich mit einem kleinen Puff. Ab hier hat jeder seinen eigenen dünnen Schweif
RB.trennungen = 0 -- so viele waren es bisher (für die Prüfungen)
local trennOrt = W.reihum(5, function(): Part
	local p = W.teil("Trennung")
	p.Transparency = 1
	local r = W.strahler(p, "Trennwolke", W.RAUCH, 1.1, 13, 180, W.zahl(1, 2.6, 3.4), W.zahl(0.1, 0.45, 1), rgb(232, 224, 212), 0.1)
	r.Drag = 4
	local s = W.strahler(p, "Trennfunken", W.SCHEIN, 0.6, 30, 180, W.zahl(0.4, 0.1), W.zahl(0, 0.1, 1), rgb(255, 214, 130), 1)
	W.striche(s, 2)
	s.Drag = 2
	p.Parent = W.ordner()
	return p
end, W.da)
local huelle = W.reihum(2, function(): Part
	local p = W.teil("Huelle", nil, METALL)
	p.Size = Vector3.new(0.9, 0.12, 2.6)
	p.Color = rgb(232, 140, 40)
	p.Transparency = 1
	p.Parent = W.ordner()
	return p
end, W.da)
local function trennen(r: any, lage: CFrame, frisch: boolean)
	r.getrennt = true
	for _, n in { "Fahne", "Spur", "Faden" } do
		local b = r.teil:FindFirstChild(n) :: Trail?
		if b then b.Enabled = n == "Faden" end
	end
	if not frisch then return end -- wer erst später dazukommt, sieht nur noch die fünf Fäden
	RB.trennungen += 1
	local p = trennOrt()
	p.CFrame = CFrame.new(lage.Position)
	W.ausstossen(p, "Trennwolke", 6)
	W.ausstossen(p, "Trennfunken", 6)
	Ton.ton("rk_klack", 1.5 + r.i * 0.08, 0.35, lage.Position, 280)
	if r.i ~= 0 then return end
	for _, s in { -1, 1 } do
		local h = huelle()
		h.CFrame = lage * CFrame.new(0, s * 0.8, 0)
		h.Transparency = 0
		TweenService:Create(h, TweenInfo.new(1.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = CFrame.new(lage * Vector3.new(s * 2, s * 9, 6)) * CFrame.new(0, -16, 0) * CFrame.Angles(s * 2.6, 1.4, s), Transparency = 1 }):Play()
	end
end

-- Pfeifen: beginnt hoch und leise und fällt, bis die Rakete da ist. Mit dem Einschlag verschwindet der Ton samt Rakete – er endet also genau dort
local pfiffe, pfeifen = 0, 0 -- so viele pfeifen in diesem Bild (wird gerade gezählt) und pfiffen im vorigen
local function pfeif(r: any, rest: number, heuler: boolean, hoehe: number)
	local sek = if heuler then RB.PFEIFEN else RB.PFEIFEN_KURZ
	if rest > sek or rest < 0 then return end
	if r.pfiff == nil then
		if not heuler and pfeifen >= 3 then return end -- es pfeift schon genug
		local s, tempo, laut = Ton.anTeil("rk_pfeifen", r.teil, if heuler then 0.2 else 0.13, if heuler then 320 else 200, false, hoehe + (r.i % 8) * 0.025)
		r.pfiff = if s then { s = s, tempo = tempo, laut = laut } else false
		pfeifen += 1 -- beginnen mehrere im selben Bild, zählt jede gleich mit
	end
	local p = r.pfiff
	if p then
		pfiffe += 1
		local x = 1 - rest / sek
		p.s.PlaybackSpeed = p.tempo * RB.PFEIF_TEMPO[1] * (RB.PFEIF_TEMPO[2] / RB.PFEIF_TEMPO[1]) ^ x
		-- Ganze Salven: jede leiser, damit alle zusammen nicht lauter sind als ein Einschlag
		p.s.Volume = math.min(2.4, p.laut * (1 + 3.6 * x) / math.sqrt(math.max(1, pfeifen / 2)))
	end
end

-- ---------- Abwehr: Abfangrakete ----------
local flaks: { any } = {}
local flakTeil = W.reihum(8, function(): Part
	local p = W.teil("Abfangrakete", nil, NEON)
	p.Size = Vector3.new(0.4, 0.4, 2)
	p.Color = rgb(255, 238, 190)
	p.Transparency = 1
	local tr = Instance.new("Trail")
	tr.Name = "Spur"
	for i, s in { -1, 1 } do
		local a = Instance.new("Attachment")
		a.Position = Vector3.new(0.3 * s, 0, 0.9)
		a.Parent = p
		if i == 1 then tr.Attachment0 = a else tr.Attachment1 = a end
	end
	tr.FaceCamera = true
	tr.Lifetime = 0.7
	tr.Color = ColorSequence.new(rgb(255, 214, 130), rgb(210, 210, 214))
	tr.Transparency = W.zahl(0.15, 0.6, 1)
	tr.LightEmission = 0.6
	tr.Enabled = false
	tr.Parent = p
	local r = W.strahler(p, "Flakwolke", W.RAUCH, 1.3, 9, 180, W.zahl(1.6, 4, 5), W.zahl(0.15, 0.45, 1), rgb(58, 56, 60), 0)
	r.Drag = 4
	p.Parent = W.ordner()
	return p
end, W.da)
-- von: Dach der Abwehr, nach: wo die Rakete beim Abschuss war, id: welche Rakete, sek: so lange fliegt das Geschoss
function RB.flak(e: any)
	if typeof(e.von) ~= "Vector3" or typeof(e.nach) ~= "Vector3" then return end
	local sek = math.clamp(tonumber(e.sek) or 0.35, 0.1, 1.5)
	local p = flakTeil()
	for i = #flaks, 1, -1 do
		if flaks[i].teil == p then table.remove(flaks, i) end
	end
	local nach = e.nach
	local r = RB.raketen[e.id]
	if r then nach = (bahn(r, os.clock() - r.start + sek)) end -- dorthin zielen, wo sie dann ist
	local von: Vector3 = (RB.ausRohr and RB.ausRohr(e.bau, nach)) or e.von
	p.CFrame = CFrame.lookAt(von, nach)
	p.Transparency = 0
	local tr = p:FindFirstChild("Spur") :: Trail
	tr.Enabled = Leistung.stufe >= 2
	table.insert(flaks, { teil = p, von = von, nach = nach, ab = os.clock(), sek = sek })
	Effekte.blitzlicht(von, rgb(255, 220, 150), 12, 0.12)
	Ton.ton("rk_flak", 0.95 + math.random() * 0.2, 0.5, von, 190)
end
local function flakBild(jetzt: number)
	for i = #flaks, 1, -1 do
		local f = flaks[i]
		local x = (jetzt - f.ab) / f.sek
		local p: Part = f.teil
		if x >= 1 then
			table.remove(flaks, i)
			p.CFrame = CFrame.lookAt(f.nach, f.nach + (f.nach - f.von))
			p.Transparency = 1;
			(p:FindFirstChild("Spur") :: Trail).Enabled = false
			W.ausstossen(p, "Flakwolke", 5)
		else
			local ort = f.von:Lerp(f.nach, x)
			p.CFrame = CFrame.lookAt(ort, ort + (f.nach - f.von))
		end
	end
end

-- Jedes Bild: Raketen entlang ihrer Bahn bewegen. meinTeam: Tarnkappen auf die eigene Basis sieht man erst im letzten Fünftel
function RB.bild(meinTeam: number?, radar: boolean?)
	local jetzt = os.clock()
	if meinTeam ~= nil then krieg = true end
	if #flaks > 0 then flakBild(jetzt) end
	pfeifen, pfiffe = pfiffe, 0
	Rkknall.bild(jetzt)
	Rkfinale.bild()
	for id, r in RB.raketen do
		local t = jetzt - r.start
		if RB.entschieden and t >= r.T then
			-- Ein Kern ist gefallen, der Server rechnet nicht mehr mit: Was noch unterwegs ist, schlägt nur noch fürs Auge ein
			RB.einschlag({ id = id, pos = r.p1, art = r.nr, r = RD.RAKETEN[r.nr].r / D.MASS })
			RB.weg(id)
		elseif t > r.T + 1.5 then
			RB.weg(id)
		elseif t >= 0 then
			local a: Art = r.art
			if r.soll then nachfuehren(r, t, jetzt) end
			local pos, q = bahn(r, t)
			local versteckt = r.tarn and r.nach == meinTeam and q < RD.TARN_AB[if radar then 2 else 1] -- mit Radar früher, genau wie die Abwehr auf dem Server
			if not r.los then
				r.los = true
				if t < 0.6 and not versteckt then abheben(r) end -- wer erst mitten im Match dazukommt, hört nicht alle Starts auf einmal; die Tarnkappe des Gegners startet still
			end
			if versteckt then continue end -- noch gar nicht gebaut: keine Spur, kein Ton, kein Licht
			-- Die Richtung zieht weich nach, sonst knickte die Rakete am Ende des Steigflugs in einem Bild um 50 Grad
			local vor = bahn(r, t + 0.05) - pos
			if vor.Magnitude > 0.001 then
				local ziel = vor.Unit
				local alt: Vector3? = r.richtung
				local dt = math.clamp(jetzt - r.bildAb, 0, 0.1)
				local neu = if alt then alt:Lerp(ziel, 1 - math.exp(-14 * dt)) else ziel
				r.richtung = if neu.Magnitude > 0.05 then neu.Unit else ziel
			end
			r.bildAb = jetzt
			local richtung: Vector3 = r.richtung or Vector3.yAxis
			local lage = CFrame.lookAt(pos, pos + richtung, if math.abs(richtung.Y) > 0.97 then Vector3.xAxis else Vector3.yAxis) * CFrame.Angles(0, 0, r.roll + t * a.rollen)
			if r.teil then r.teil.CFrame = lage else erscheinen(r, lage) end
			if r.brausen then brausen(r, pos, r.T - t, jetzt) end
			if Leistung.stufe >= 2 then
				flackern(r, jetzt, if q <= 0 then RB.STEIGFLAMME else math.max(1, RB.STEIGFLAMME - q * 12))
			elseif q > 0 and not r.kurz then
				r.kurz = true
				flammeStellen(r, 1)
			end
			if r.faden and not r.getrennt and q >= RB.TRENN then trennen(r, lage, q < RB.TRENN + 0.1) end
			if a == ART.heuler then pfeif(r, r.T - t, true, 0.93) elseif RB.PFEIFT[r.kenn] then pfeif(r, r.T - t, false, RB.PFEIFT[r.kenn]) end
			if t < SAEULE_SEK and not a.klein and jetzt >= (r.saeuleAb or 0) and not (r.faden and (r.i > 0 or r.getrennt)) then
				r.saeuleAb = jetzt + SAEULE_TAKT
				saeule(r, pos, q <= 0)
			end
			zielBild(r, t)
		elseif r.i == 0 and not r.gezuendet and not (r.tarn and r.nach == meinTeam) then
			-- Noch im Schacht. Die eigene Tarnkappe hört und sieht man, die des Gegners verrät sich nicht
			if t >= -r.vor and not r.offen then
				r.offen = true
				vorlauf(r, "vor")
			end
			if t >= -RB.ZUENDUNG and r.offen then
				r.gezuendet = true
				vorlauf(r, "zuendung")
			end
		end
	end
end

-- ---------- Einschläge ----------
local function wuerfeln(): number return 0.92 + math.random() * 0.16 end
-- Dreck und Brocken, die vom Einschlag hochspritzen
local erdOrt = W.reihum(6, function(): Part
	local p = W.teil("Erdfontaene")
	p.Transparency = 1
	p.Size = Vector3.new(1, 0.2, 1)
	local e = W.strahler(p, "Erde", W.RAUCH, 1.25, 50, 15, W.zahl(1, 3, 4.6), W.zahl(0.1, 0.35, 1), rgb(120, 100, 80), 0)
	e.Drag = 1.2
	e.Acceleration = Vector3.new(0, -52, 0)
	e.RotSpeed = NumberRange.new(-60, 60)
	local b = W.strahler(p, "Erdbrocken", W.SPAN, 1.4, 60, 26, W.zahl(0.55, 0.4), W.zahl(0, 0, 1), rgb(90, 76, 62), 0)
	b.Acceleration = Vector3.new(0, -90, 0)
	b.RotSpeed = NumberRange.new(-420, 420)
	p.Parent = W.ordner()
	return p
end, W.da)
local function fontaene(pos: Vector3, f: number, boden: Color3?)
	local p = erdOrt()
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0))
	local e, b = p:FindFirstChild("Erde") :: ParticleEmitter, p:FindFirstChild("Erdbrocken") :: ParticleEmitter
	local ton = (boden or rgb(120, 100, 80)):Lerp(rgb(70, 60, 52), 0.35)
	e.Size = W.zahl(1 * f, 3 * f, 4.6 * f)
	e.Speed = NumberRange.new(20 * f ^ 0.5, 52 * f ^ 0.5)
	e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, ton:Lerp(rgb(255, 150, 70), 0.5)), ColorSequenceKeypoint.new(0.14, ton), ColorSequenceKeypoint.new(1, ton:Lerp(rgb(255, 255, 255), 0.16)) }) -- unten noch vom Feuer beschienen
	b.Color = ColorSequence.new(ton:Lerp(SCHWARZ, 0.3))
	W.ausstossen(p, "Erde", math.ceil(12 * f))
	W.ausstossen(p, "Erdbrocken", math.ceil(9 * f))
end

-- Titan: Atompilz – Feuerball, Stiel, Hut und eine Staubwelle über den Boden
local pilzOrt = W.reihum(2, function(): Part
	local p = W.teil("Atompilz")
	p.Transparency = 1
	p.Size = Vector3.new(5, 1, 5)
	local b = W.strahler(p, "Pilzfeuer", W.FEUERBALL, 1.3, 20, 180, W.zahl(9, 17, 21), W.zahl(0, 0.15, 0.6, 1), rgb(255, 255, 255), 0.7)
	b.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 246, 222)), ColorSequenceKeypoint.new(0.3, rgb(255, 190, 110)), ColorSequenceKeypoint.new(0.65, rgb(206, 88, 40)), ColorSequenceKeypoint.new(1, rgb(80, 44, 34)) })
	b.Drag = 3.5
	b.Acceleration = Vector3.new(0, 26, 0)
	local s = W.strahler(p, "Pilzstiel", W.RAUCH, 4.6, 36, 7, W.zahl(5, 10, 14), W.zahl(0, 0.1, 0.5, 1), rgb(120, 108, 100), 0)
	s.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 150, 66)), ColorSequenceKeypoint.new(0.18, rgb(92, 68, 56)), ColorSequenceKeypoint.new(1, rgb(112, 106, 102)) })
	s.Drag = 0.9
	s.RotSpeed = NumberRange.new(-25, 25)
	local w = W.strahler(p, "Staubwelle", W.RAUCH, 1.9, 62, 4, W.zahl(4, 10, 13), W.zahl(0.2, 0.5, 1), rgb(186, 164, 136), 0)
	ringsum(w)
	w.Drag = 2.6
	local kopf = Instance.new("Attachment")
	kopf.Name = "Kopf"
	kopf.Position = Vector3.new(0, 30, 0)
	kopf.Parent = p
	local h = W.strahler(kopf, "Pilzhut", W.RAUCH, 5.4, 24, 80, W.zahl(9, 17, 22), W.zahl(0, 0.1, 0.5, 1), rgb(130, 118, 110), 0)
	h.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 168, 84)), ColorSequenceKeypoint.new(0.2, rgb(150, 88, 58)), ColorSequenceKeypoint.new(0.45, rgb(98, 78, 68)), ColorSequenceKeypoint.new(1, rgb(118, 112, 108)) })
	h.Drag = 1.6
	h.Acceleration = Vector3.new(0, 1.5, 0)
	h.RotSpeed = NumberRange.new(-20, 20)
	p.Parent = W.ordner()
	return p
end, W.da)
local function atompilz(pos: Vector3)
	local p = pilzOrt()
	p.CFrame = CFrame.new(pos + Vector3.new(0, 1, 0))
	W.ausstossen(p, "Pilzfeuer", 16)
	W.ausstossen(p, "Staubwelle", 34)
	-- Stiel und Hut quellen nacheinander nach
	for i = 0, 5 do
		task.delay(i * 0.12, function() W.ausstossen(p, "Pilzstiel", 6) end)
	end
	for i = 0, 2 do
		task.delay(0.5 + i * 0.16, function()
			local h = p:FindFirstChild("Pilzhut", true)
			if h and h:IsA("ParticleEmitter") then W.strahlen(h, W.menge(14), 3) end
		end)
	end
end

-- EMP: eine blaue Kugel bläht sich auf, dazu Blitze nach allen Seiten
local empOrt = W.reihum(2, function(): Part
	local p = W.teil("EmpWelle", Enum.PartType.Ball, Enum.Material.ForceField)
	p.Color = rgb(80, 190, 255)
	p.Transparency = 1
	local b = W.strahler(p, "EmpBlitze", W.SCHEIN, 0.6, 80, 180, W.zahl(0.9, 0.2), W.zahl(0, 0.2, 1), rgb(190, 236, 255), 1)
	W.striche(b, 3)
	b.Color = ColorSequence.new(rgb(230, 248, 255), rgb(60, 150, 255))
	b.Shape = Enum.ParticleEmitterShape.Sphere
	b.Drag = 2
	p.Parent = W.ordner()
	return p
end, W.da)
local function empWelle(pos: Vector3, weit: number)
	local p = empOrt()
	p.CFrame = CFrame.new(pos)
	p.Size = Vector3.new(4, 4, 4)
	W.ausstossen(p, "EmpBlitze", 40)
	p.Transparency = 0
	TweenService:Create(p, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(weit * 2, weit * 2, weit * 2) }):Play()
	TweenService:Create(p, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Transparency = 1 }):Play()
	for i = 0, 2 do
		task.delay(i * 0.14, function() Effekte.ring(Vector3.new(pos.X, 0.6, pos.Z), rgb(90, 200, 255), weit * 2.2, 0.6) end)
	end
	Effekte.blitzlicht(pos + Vector3.new(0, 4, 0), rgb(90, 190, 255), 58, 0.7)
end

-- Magnet: Metallschnipsel fliegen von allen Seiten herein, Ringe ziehen sich zusammen
local sogOrt = W.reihum(2, function(): Part
	local p = W.teil("Magnetsog", Enum.PartType.Ball)
	p.Transparency = 1
	p.Size = Vector3.new(26, 26, 26)
	local s = W.strahler(p, "Schrottsog", W.SPAN, 0.6, 26, 0, W.zahl(0.7, 0.3), W.zahl(0.2, 0, 0), rgb(255, 214, 92), 0.4)
	s.Shape = Enum.ParticleEmitterShape.Sphere
	s.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	s.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	s.Speed = NumberRange.new(19, 25)
	s.Lifetime = NumberRange.new(0.45, 0.6)
	s.Color = ColorSequence.new(rgb(196, 204, 218), rgb(255, 206, 60))
	s.RotSpeed = NumberRange.new(-500, 500)
	p.Parent = W.ordner()
	return p
end, W.da)

-- Heuler und Schwarm: viele kurze Einschläge dicht hintereinander
local function kleinerEinschlag(pos: Vector3, radius: number, boden: Color3?)
	Effekte.explosion(pos, radius, "rakete")
	fontaene(pos, 0.8, boden)
	if boden then Rkknall.krater(pos, radius * 0.5, 2.2) end
	Knallton.knall({ name = "rk_klein", tempo = 0.88 + math.random() * 0.26, laut = 0.8, weit = 300, wucht = 0.65, riss = 0.35, druck = 0.3, hall = 0.3, hallWeit = 480, krieg = true }, pos)
end
local function grosserEinschlag(pos: Vector3, radius: number, boden: Color3?, f: number)
	Effekte.explosion(pos, radius, "rakete")
	fontaene(pos, f, boden)
	Rkknall.truemmer(pos, 0.7 + f * 0.35, math.ceil(5 * f), { (boden or rgb(120, 100, 80)):Lerp(SCHWARZ, 0.4), rgb(84, 78, 74), rgb(58, 56, 60) }, if boden then Enum.Material.Slate else METALL)
	if f >= 1 then Rkknall.druckwelle(pos, radius * 2.6) end
	if boden then Rkknall.krater(pos, radius * 0.7, 3 + f * 1.5) end
	if f >= 0.8 then Rkknall.nachbrand(pos, 0.7 + f * 0.35, 3 + f * 1.6) end
	-- Trockener Knall, Druck im Bauch, Trümmerregen, langer Nachhall: je größer, desto tiefer (Knallton.luau)
	Knallton.knall({ name = "rk_einschlag", tempo = wuerfeln() * (1.12 - 0.12 * f), laut = 0.95, weit = 320, wucht = f, riss = 0.55, druck = 0.35 + 0.22 * f, truemmer = 0.45, hall = 0.55, hallWeit = 640, krieg = true }, pos)
end
-- Bohrer: Er frisst sich in den Kern, eine Garbe glühender Späne schießt senkrecht heraus
local bohrOrt = W.reihum(2, function(): Part
	local p = W.teil("Bohrloch")
	p.Transparency = 1
	p.Size = Vector3.new(1.5, 0.4, 1.5)
	local s = W.strahler(p, "Bohrspaene", W.SCHEIN, 1.1, 62, 16, W.zahl(0.6, 0.3, 0.05), W.zahl(0, 0.1, 1), rgb(255, 190, 90), 1)
	W.striche(s, 3)
	s.Color = ColorSequence.new(rgb(255, 238, 180), rgb(240, 84, 20))
	s.Acceleration = Vector3.new(0, -80, 0)
	local e = W.strahler(p, "Stahlspaene", W.SPAN, 1.3, 44, 30, W.zahl(0.5, 0.35), W.zahl(0, 0, 1), rgb(150, 158, 172), 0)
	e.Acceleration = Vector3.new(0, -90, 0)
	e.RotSpeed = NumberRange.new(-600, 600)
	p.Parent = W.ordner()
	return p
end, W.da)
local schwallOrt = W.reihum(2, function(): Part
	local p = W.teil("Brandschwall")
	p.Transparency = 1
	p.Size = Vector3.new(3, 0.5, 3)
	local f = W.strahler(p, "Feuerschwall", W.FEUER, 0.95, 46, 5, W.zahl(1.6, 3.2, 0.6), W.zahl(0, 0.25, 1), rgb(255, 180, 80), 0.9)
	ringsum(f)
	f.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 226, 150)), ColorSequenceKeypoint.new(0.5, rgb(246, 122, 38)), ColorSequenceKeypoint.new(1, rgb(140, 36, 14)) })
	f.Speed = NumberRange.new(16, 46)
	f.Drag = 3
	f.Acceleration = Vector3.new(0, 2, 0)
	p.Parent = W.ordner()
	return p
end, W.da)
-- Nebelwerfer: Der Kessel platzt, der Qualm quillt flach auseinander (die Wolke selbst kommt mit RB.rauch)
local qualmOrt = W.reihum(2, function(): Part
	local p = W.teil("Nebelplatzer")
	p.Transparency = 1
	p.Size = Vector3.new(4, 0.6, 4)
	local q = W.strahler(p, "Nebelschwall", W.RAUCH, 2.4, 40, 4, W.zahl(4, 9, 12), W.zahl(0.2, 0.45, 1), rgb(206, 214, 210), 0)
	ringsum(q)
	q.Drag = 2
	q.RotSpeed = NumberRange.new(-30, 30)
	p.Parent = W.ordner()
	return p
end, W.da)
type Knall = (pos: Vector3, radius: number, boden: Color3?, i: number?) -> () -- i = die wievielte der Salve (0 = erste)
local EINSCHLAG: { [string]: Knall } = {
	heuler = kleinerEinschlag,
	schwarm = kleinerEinschlag,
	hammer = function(pos, radius, boden) grosserEinschlag(pos, radius, boden, 1.7) end,
	titan = function(pos, radius, boden)
		grosserEinschlag(pos, radius, boden, 2.2)
		atompilz(pos)
		Effekte.blitzlicht(pos + Vector3.new(0, 6, 0), rgb(255, 214, 150), 60, 1.1)
		for i = 1, 2 do
			task.delay(0.12 * i, function() Effekte.ring(pos + Vector3.new(0, 0.3 + i * 0.2, 0), rgb(224, 204, 176), radius * (2.6 + i), 0.7, 0.5) end)
		end
		Rkknall.spaet(pos, function(g)
			Ton.ton("rk_titan", 1, 1.1, pos, 560, g)
			Ton.ton("rk_druck", 0.85, 1, pos, 420)
		end)
		-- Auch wer weit weg steht, spürt ihn
		local cam = workspace.CurrentCamera
		local d = if cam then (cam.CFrame.Position - pos).Magnitude else 999
		Effekte.beben = math.min(1, Effekte.beben + math.clamp(1 - d / 420, 0, 1) * 0.5)
	end,
	emp = function(pos, radius, _boden)
		empWelle(pos, radius)
		Rkknall.spaet(pos, function(g)
			Ton.ton("rk_emp", 1, 1, pos, 380, g)
			Ton.ton("rk_blitz", wuerfeln(), 0.7, pos, 240, g)
		end)
	end,
	inferno = function(pos, radius, boden)
		grosserEinschlag(pos, radius, boden, 1.3)
		-- Brennender Treibstoff schwappt flach nach allen Seiten
		local p = schwallOrt()
		p.CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0))
		W.ausstossen(p, "Feuerschwall", 26)
		Rkknall.spaet(pos, function(g) Ton.ton("rk_feuer", 0.9, 0.8, pos, 300, g) end)
	end,
	magnet = function(pos, radius, boden)
		grosserEinschlag(pos, radius * 0.7, boden, 0.8)
		local p = sogOrt()
		p.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
		W.ausstossen(p, "Schrottsog", 44)
		for i = 0, 2 do
			task.delay(i * 0.13, function() Effekte.ring(pos + Vector3.new(0, 0.5, 0), if i % 2 == 0 then rgb(190, 110, 255) else rgb(216, 196, 226), radius * 1.8, 0.5, 0.35) end)
		end
		Rkknall.spaet(pos, function(g) Ton.ton("rk_blitz", 0.7, 0.6, pos, 240, g) end)
	end,
	bohrer = function(pos, radius, boden)
		grosserEinschlag(pos, radius, boden, 1.1)
		local p = bohrOrt()
		p.CFrame = CFrame.new(pos + Vector3.new(0, 0.4, 0))
		for i = 0, 3 do
			task.delay(i * 0.12, function()
				W.ausstossen(p, "Bohrspaene", 16)
				W.ausstossen(p, "Stahlspaene", 6)
			end)
		end
		Rkknall.spaet(pos, function(g) Ton.ton("rk_presse", 1.5, 0.8, pos, 260, g) end) -- Stahl reißt
	end,
	nebel = function(pos, radius, _boden)
		local p = qualmOrt()
		p.CFrame = CFrame.new(pos + Vector3.new(0, 0.6, 0))
		W.ausstossen(p, "Nebelschwall", 30)
		Effekte.ring(pos + Vector3.new(0, 0.5, 0), rgb(214, 224, 220), radius * 2, 0.7, 0.4)
		Rkknall.spaet(pos, function(g)
			Ton.ton("rk_dampf", 0.7, 1, pos, 300, g)
			Ton.ton("rk_klein", 0.75, 0.6, pos, 260, g)
		end)
	end,
	doppel = function(pos, radius, boden)
		grosserEinschlag(pos, radius, boden, 1.35)
		-- Der zweite Sprengkopf zündet einen Augenblick nach dem ersten, tiefer im Krater
		task.delay(0.17, function()
			Effekte.explosion(pos + Vector3.new(0, 1.2, 0), radius * 0.7, "rakete")
			fontaene(pos, 1, boden)
			Rkknall.spaet(pos, function(g)
				Ton.ton("rk_einschlag", 0.8 * wuerfeln(), 0.7, pos, 320, g)
				Ton.ton("rk_druck", 1.1, 0.7, pos, 320)
			end)
		end)
	end,
}
-- Koloss, Streurakete, Bunkerbrecher und Störrakete (shared/RkWaren.luau)
for id, f in Rkknall.bauen({ gross = grosserEinschlag, klein = kleinerEinschlag, pilz = atompilz, ringsum = ringsum }) do EINSCHLAG[id] = f end

-- e: Nachricht „rkEinschlag“ { id, pos, r, art }
function RB.einschlag(e: any)
	local r = RB.raketen[e.id]
	RB.weg(e.id)
	if typeof(e.pos) ~= "Vector3" then return end
	krieg = true
	local radius = tonumber(e.r) or 15
	local Rk = RD.RAKETEN[tonumber(e.art) or (if r then r.nr else 0)]
	local pos, boden = oberkante(e.pos)
	local wie = if Rk then EINSCHLAG[Rk.id] else nil
	local i = if r then r.i else 0
	if wie then wie(pos, radius, boden, i) else grosserEinschlag(pos, radius, boden, 1) end
	if RB.beiEinschlag then RB.beiEinschlag(pos) end
	local stoss = RB.stoss
	if stoss then
		if Rk and Rk.id == "streu" and i > 0 then task.delay(i * Rkknall.STREUPAUSE, function() stoss(pos, radius) end) else stoss(pos, radius) end
	end
end

-- Abgefangen: Die Rakete zerplatzt in der Luft, brennende Stücke regnen herunter
local stueckOrt = W.reihum(5, function(): Part
	local p = W.teil("Raketenreste")
	p.Transparency = 1
	p.Size = Vector3.new(1.5, 1.5, 1.5)
	local g = W.strahler(p, "Glutregen", W.SCHEIN, 2, 26, 180, W.zahl(0.75, 0.5, 0.1), W.zahl(0, 0.1, 1), rgb(255, 180, 80), 1)
	g.Color = ColorSequence.new(rgb(255, 226, 150), rgb(226, 62, 20))
	g.Acceleration = Vector3.new(0, -34, 0)
	g.Drag = 0.6
	local b = W.strahler(p, "Raketenteile", W.SPAN, 2, 24, 180, W.zahl(0.5, 0.4), W.zahl(0, 0, 0, 1), rgb(120, 126, 140), 0)
	b.Acceleration = Vector3.new(0, -44, 0)
	b.RotSpeed = NumberRange.new(-500, 500)
	p.Parent = W.ordner()
	return p
end, W.da)
-- e: Nachricht „rkWeg“ { id, pos, art }
function RB.abgefangen(e: any)
	local r = RB.raketen[e.id]
	RB.weg(e.id)
	if typeof(e.pos) ~= "Vector3" then return end
	krieg = true
	local a: Art? = if r then r.art else nil
	local klein = a ~= nil and a.klein == true
	Effekte.explosion(e.pos, if klein then 5 elseif a == ART.titan then 14 else 8, "rakete")
	local p = stueckOrt()
	p.CFrame = CFrame.new(e.pos)
	local b = p:FindFirstChild("Raketenteile") :: ParticleEmitter
	if a then b.Color = ColorSequence.new(a.farbe:Lerp(SCHWARZ, 0.25)) end
	W.ausstossen(p, "Glutregen", if klein then 10 else 24)
	W.ausstossen(p, "Raketenteile", if klein then 4 else 10)
	Rkknall.spaet(e.pos, function(g) Ton.ton("rk_abfang", wuerfeln() * (if klein then 1.15 else 0.95), 0.9, e.pos, 280, g) end)
	if RB.stoss then RB.stoss(e.pos, 6) end
end

-- Ein Kern fällt: Das große Finale steht in Rkfinale.luau. Man sieht und hört es auf der ganzen Karte, in beiden Teams.
-- weiter: alle gegen alle, das Match geht weiter und die Raketen fliegen zu Ende (kurze Fassung)
Rkfinale.bauen({ pilz = atompilz, fontaene = fontaene, stoss = function(pos: Vector3, radius: number) if RB.stoss then RB.stoss(pos, radius) end end })
function RB.kernFaellt(pos: Vector3, weiter: boolean?)
	krieg = true
	if not weiter then RB.entschieden = true end
	Rkfinale.start(pos, weiter)
end
function RB.faelltMit(pos: any)
	krieg = true
	Rkfinale.dazu(pos)
end

-- ---------- Brandfeld (Inferno) ----------
local braende: { [Instance]: boolean } = {}
function RB.brand(pos: Vector3, radius: number, sek: number)
	local p = W.teil("Brandfeld", Enum.PartType.Cylinder, NEON)
	p.Color = rgb(255, 104, 30)
	p.Transparency = 0.35
	p.Size = Vector3.new(0.3, radius * 2, radius * 2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	-- innen verkohlt, außen bleibt ein glühender Rand: Man sieht genau, bis wohin es brennt
	local innen = W.teil("Brandboden", Enum.PartType.Cylinder, GLATT)
	innen.Color = rgb(44, 30, 26)
	innen.Transparency = 0.2
	innen.Size = Vector3.new(0.3, radius * 2 - 1.5, radius * 2 - 1.5)
	innen.CFrame = p.CFrame + Vector3.new(0, 0.05, 0)
	innen.Parent = p
	local flaeche = W.teil("Brandflaeche")
	flaeche.Transparency = 1
	flaeche.Size = Vector3.new(radius * 1.9, 0.4, radius * 1.9)
	flaeche.CFrame = CFrame.new(pos + Vector3.new(0, 0.5, 0))
	flaeche.Parent = p
	-- „Disc“ verteilt die Teilchen über die runde Fläche und schickt sie nach oben („Cylinder“ schösse sie flach zur Seite: So war es beim ersten Versuch)
	local function streuen(e: ParticleEmitter, rate: number, rand: boolean?)
		e.Shape = Enum.ParticleEmitterShape.Disc
		e.ShapeStyle = if rand then Enum.ParticleEmitterShapeStyle.Surface else Enum.ParticleEmitterShapeStyle.Volume
		e.EmissionDirection = Enum.NormalId.Top
		e.Rate = W.menge(rate)
		e.Enabled = true
	end
	for i = 0, 1 do -- einmal über die ganze Fläche, einmal am Rand entlang
		local f = W.strahler(flaeche, if i == 0 then "Brandflammen" else "Brandsaum", W.FEUER, 1.1, 11, 6, if i == 0 then W.zahl(3.4, 6, 2) else W.zahl(2.4, 4, 1.4), W.zahl(0.4, 0, 0.3, 1), rgb(255, 150, 60), 1)
		f.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(255, 226, 140)), ColorSequenceKeypoint.new(0.4, rgb(255, 140, 40)), ColorSequenceKeypoint.new(1, rgb(190, 40, 10)) })
		f.Rotation = NumberRange.new(-25, 25)
		f.RotSpeed = NumberRange.new(-40, 40)
		streuen(f, radius * (if i == 0 then 4.5 else 3), i == 1)
	end
	streuen(W.strahler(flaeche, "Brandglut", W.SCHEIN, 2.2, 12, 20, W.zahl(0.34, 0.2, 0.05), W.zahl(0, 0.2, 1), rgb(255, 150, 50), 1), radius * 1.2)
	if Leistung.stufe >= 2 then
		local r = W.strahler(flaeche, "Brandrauch", W.RAUCH, 3, 10, 10, W.zahl(3, 7, 10), W.zahl(1, 0.6, 0.8, 1), rgb(60, 54, 52), 0)
		r.RotSpeed = NumberRange.new(-25, 25)
		streuen(r, radius * 0.5)
	end
	if Leistung.stufe >= 3 then
		local l = Instance.new("PointLight")
		l.Color = rgb(255, 130, 50)
		l.Range = math.min(60, radius * 2)
		l.Brightness = 1.6
		l.Shadows = false
		l.Parent = flaeche
	end
	p.Parent = W.ordner()
	braende[p] = true
	Ton.anTeil("rk_brand", p, 0.7, radius * 4 + 40, true)
	task.delay(math.max(0.1, sek - 0.3), function()
		if not p.Parent then return end
		for _, e in flaeche:GetChildren() do
			if e:IsA("ParticleEmitter") then e.Enabled = false end
		end
		local s = p:FindFirstChildOfClass("Sound")
		if s then TweenService:Create(s, TweenInfo.new(0.8), { Volume = 0 }):Play() end
		TweenService:Create(p, TweenInfo.new(1.2), { Transparency = 1 }):Play()
		TweenService:Create(innen, TweenInfo.new(1.2), { Transparency = 1 }):Play()
	end)
	task.delay(sek + 1.6, function()
		braende[p] = nil
		p:Destroy()
	end)
end

-- ---------- Rauchwolke (Nebelwerfer) ----------
-- Ein heller Ring zeigt genau, bis wohin sie reicht. Darin liegen Ballen (auf jeder Grafik-Stufe), ab „Mittel“ quillt echter Rauch dazu.
function RB.rauch(pos: Vector3, radius: number, sek: number)
	local p = W.teil("Nebelfeld", Enum.PartType.Cylinder, GLATT)
	p.Color = rgb(196, 206, 202)
	p.Transparency = 0.72
	p.Size = Vector3.new(0.3, radius * 2, radius * 2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	local teile: { BasePart } = { p }
	-- Rand aus kurzen Stücken: der sieht auch von schräg oben noch aus wie eine Grenze
	local n = 20
	for i = 1, n do
		if i % 2 == 0 then
			local w = i * 2 * math.pi / n
			local s = W.teil("Nebelrand")
			s.Color = rgb(226, 234, 230)
			s.Transparency = 0.25
			s.Size = Vector3.new(2 * math.pi * radius / n, 0.35, 0.6)
			s.CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, w, 0) * CFrame.new(0, 0, radius - 0.4)
			s.Parent = p
			table.insert(teile, s)
		end
	end
	local ballen = if Leistung.stufe >= 2 then 5 else 8
	for i = 1, ballen do
		local w, weit = i * 2.4, if i == 1 then 0 else radius * (0.35 + 0.3 * ((i * 0.618) % 1))
		local d = math.min(radius * 0.9, 2 * (radius - weit))
		local b = W.teil("Nebelballen", Enum.PartType.Ball, GLATT)
		b.Color = rgb(196 + i * 3, 204 + i * 3, 202 + i * 3)
		b.Transparency = 1
		b.Size = Vector3.new(d * 0.4, d * 0.4, d * 0.4)
		local ort = pos + Vector3.new(math.cos(w) * weit, d * 0.12, math.sin(w) * weit)
		b.CFrame = CFrame.new(ort)
		b.Parent = p
		table.insert(teile, b)
		TweenService:Create(b, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Size = Vector3.new(d, d, d), Transparency = if Leistung.stufe >= 2 then 0.62 else 0.42 }):Play()
	end
	if Leistung.stufe >= 2 then
		local flaeche = W.teil("Nebelflaeche")
		flaeche.Transparency = 1
		flaeche.Size = Vector3.new(radius * 1.7, 0.4, radius * 1.7)
		flaeche.CFrame = CFrame.new(pos + Vector3.new(0, 0.6, 0))
		flaeche.Parent = p
		local r = W.strahler(flaeche, "Nebel", W.RAUCH, 4.2, 4, 14, W.zahl(7, 12, 15), W.zahl(1, 0.45, 0.55, 1), rgb(206, 214, 210), 0)
		r.Shape = Enum.ParticleEmitterShape.Disc
		r.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		r.EmissionDirection = Enum.NormalId.Top
		r.RotSpeed = NumberRange.new(-18, 18)
		r.Rate = W.menge(if Leistung.stufe >= 3 then 13 else 7)
		r.Enabled = true
	end
	p.Parent = W.ordner()
	braende[p] = true
	Ton.anTeil("rk_dampf", p, 0.35, radius * 2 + 50, true, 0.55)
	task.delay(math.max(0.1, sek - 0.8), function()
		if not p.Parent then return end
		for _, e in p:GetDescendants() do
			if e:IsA("ParticleEmitter") then e.Enabled = false end
			if e:IsA("Sound") then TweenService:Create(e, TweenInfo.new(0.8), { Volume = 0 }):Play() end
		end
		for _, t in teile do TweenService:Create(t, TweenInfo.new(1), { Transparency = 1 }):Play() end
	end)
	task.delay(sek + 2.2, function()
		braende[p] = nil
		p:Destroy()
	end)
end

-- Match vorbei: Raketen, Feuer, Rauchwolken, Zielkreise und Abfangraketen weg
function RB.alleWeg()
	RB.entschieden = false
	for id in RB.raketen do RB.weg(id) end
	-- (wird in den anderen Spielarten alle 0,3 s gerufen: Dort gehören Splitter und Klang den Granaten)
	if krieg then
		krieg = false
		Rkfinale.alleWeg()
		Rkknall.alleWeg()
		Knallton.ruhe()
	end
	for p in braende do p:Destroy() end
	table.clear(braende)
	for _, f in flaks do
		f.teil.Transparency = 1;
		(f.teil:FindFirstChild("Spur") :: Trail).Enabled = false
	end
	table.clear(flaks)
end

return RB
