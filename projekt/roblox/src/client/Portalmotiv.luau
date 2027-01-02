--!strict
-- Portalmotiv (02.01.): das Wahrzeichen mitten im Wirbel – ein kleines Standbild je Spielart, aus richtigen Körpern gebaut und vom Licht der Halle beschienen, nicht mehr ein
-- schwarzer Umriss. Es steht vor dem hellen Auge des Wirbels; dahinter liegt je Körper ein etwas größeres, leuchtendes Stück („Lichtkante“): Gegenlicht, das seine Form nachzeichnet.
--   dm  Ein Kämpfer mit Gewehr, zwei Gegner im Dunst · tdm  Rot gegen Blau, die Läufe kreuzen sich · gg  ein schwerer Revolver dreht sich, Patronen kreisen um ihn
--   bz  Einer rennt, so schnell er kann · kl  Einer schwebt, um seine Kraftkugel kreisen Kristalle · rk  die Rakete hebt ab · zm  drei Zombies wanken heran
-- Ein Teil: { Form, Glied, x, y, z, Breite, Höhe, Tiefe, Drehung in Grad (um Z), Stoff, Farbe }   Maße in Studs, y = 0 ist der Boden, −z zeigt zum Betrachter
--   Form: b Kasten · o Walze zum Betrachter · h Walze, steht · q Walze, liegt · e Ei · k Keil, rechts hoch · j Keil, links hoch
--   Stoff: m Metall · g glatt · l leuchtet (Auge, Lampe) · r Lichtkante · d Dunst (ferne Gestalt, leuchtet matt in der Farbe des Himmels)
-- Die Reihenfolge zählt: „Niedrig“ nimmt die ersten fünf (und bewegt nichts), „Mittel“ acht, „Hoch“ alle.
-- Bewegung: Jedes Glied hat eine Lage aus der Zeit (Sinus, kein Zufall je Bild, keine Kette von Tweens). So läuft sie in jedem Bild weiter und ist bei jeder Bildrate gleich.
local ST = require(script.Parent.Portalstoff)
local PO = {}
local V, rgb, PI = Vector3.new, Color3.fromRGB, math.pi
local sin, cos = math.sin, math.cos
PO.MENGE = { 5, 8, 18 }
PO.VOR = 0.1 -- so weit hinter der Öffnung steht das Motiv

type Teil = { any }
type Glieder = { CFrame }
export type Motiv = { teile: { Teil }, glieder: number, bewegen: (T: number, leb: number, g: Glieder) -> (), strahl: Teil? }
export type Stueck = { t: Part, glied: number, lage: CFrame, teil: Teil, mass: Vector3 }
export type Stand = { stuecke: { Stueck }, strahl: Beam?, duese: Attachment?, art: string, g: Glieder, seite: number, bewegen: (T: number, leb: number, g: Glieder) -> () }

local NULL = CFrame.new()
-- Dreht um einen Punkt (Gelenk)
local function um(x: number, y: number, z: number, rx: number, ry: number, rz: number): CFrame
	return CFrame.new(x, y, z) * CFrame.Angles(rx, ry, rz) * CFrame.new(-x, -y, -z)
end

-- Roboter wie im Spiel: kantiger Rumpf, breiter Kopf mit leuchtendem Blick. gr: Größe (1 = 5,5 Studs hoch). Glieder ab n: Rumpf, Kopf, Arm links, Arm rechts, Bein links, Bein rechts
local function roboter(l: { Teil }, n: number, x: number, y: number, z: number, gr: number, haut: Color3, dunkel: Color3, blick: Color3)
	local function t(form: string, g: number, px: number, py: number, pz: number, b: number, h: number, d: number, stoff: string, f: Color3)
		table.insert(l, { form, n + g, x + px * gr, y + py * gr, z + pz * gr, b * gr, h * gr, d * gr, 0, stoff, f })
	end
	t("b", 0, 0, 3.05, 0, 1.9, 1.9, 1.15, "m", haut)
	t("b", 1, 0, 4.72, 0, 1.75, 1.2, 1.25, "m", haut:Lerp(Color3.new(1, 1, 1), 0.08))
	t("b", 4, -0.52, 1.05, 0, 0.72, 2.1, 0.85, "g", dunkel)
	t("b", 5, 0.52, 1.05, 0, 0.72, 2.1, 0.85, "g", dunkel)
	t("b", 1, 0, 4.76, -0.64, 1.25, 0.3, 0.1, "l", blick)
	t("b", 2, -1.28, 2.95, 0, 0.58, 1.95, 0.7, "g", dunkel:Lerp(haut, 0.5))
	t("b", 3, 1.28, 2.95, 0, 0.58, 1.95, 0.7, "g", dunkel:Lerp(haut, 0.5))
end
-- Lichtkante: dasselbe Stück, rundum gut eine Handbreit größer, dahinter
local function kanten(l: { Teil }, von: number, zahl: number, f: Color3, dick: number)
	for i = von, von + zahl - 1 do
		local q = l[i]
		table.insert(l, { q[1], q[2], q[3], q[4] + dick * 0.25, q[5] + q[8] * 0.3, q[6] + dick, q[7] + dick, q[8] * 0.55, q[9], "r", f })
	end
end

local BAU: { [string]: (st: ST.Stoff) -> Motiv } = {
	dm = function(st)
		local l: { Teil } = {}
		roboter(l, 1, 0, 0.7, 0, 1.95, rgb(150, 52, 48), rgb(58, 46, 50), rgb(255, 120, 70))
		table.insert(l, { "b", 7, 0.6, 5.5, -2, 4.6, 0.75, 0.7, 24, "m", rgb(64, 62, 70) }) -- Gewehr quer vor der Brust
		kanten(l, 1, 2, st.glut, 0.34)
		table.insert(l, { "q", 7, 3.5, 6.8, -2, 2.6, 0.34, 0.34, 24, "m", rgb(104, 102, 112) })
		table.insert(l, { "b", 7, 0.1, 4.55, -2, 0.55, 1.5, 0.6, 12, "m", rgb(48, 46, 54) })
		for i, x in { -4.6, 4.5 } do -- zwei weitere, fern im Dunst
			table.insert(l, { "b", 7 + i, x, 5.1, 1, 1.5, 2, 0.5, 0, "d", st.himmel[2] })
			table.insert(l, { "b", 7 + i, x, 6.9, 1, 1.3, 1, 0.5, 0, "d", st.himmel[2] })
			table.insert(l, { "b", 7 + i, x, 2.6, 1, 1.1, 3, 0.5, 0, "d", st.himmel[2] })
		end
		return { teile = l, glieder = 9, bewegen = function(T, leb, g)
			local atem = 0.5 + 0.5 * leb
			local r = CFrame.new(0, 0.1 * sin(T * 1.9) * atem, 0) * um(0, 1, 0, 0, 0.16 * sin(T * 0.53) * atem, 0.018 * sin(T * 0.95))
			g[1] = r
			g[2] = r * um(0, 8.6, 0, 0.05 * sin(T * 0.7), 0.34 * sin(T * 0.53 + 0.6) * atem, 0)
			g[7] = r * um(0, 5.5, 0, 0, 0, 0.05 * sin(T * 1.9 + 0.5) * atem)
			g[3] = r * um(-2.5, 8.2, 0, 0.5, 0, 0.42 + 0.03 * sin(T * 1.9))
			g[4] = r * um(2.5, 8.2, 0, 0.9, 0, -0.5 + 0.03 * sin(T * 1.9))
			g[5], g[6] = um(-1, 4.8, 0, 0, 0, -0.09), um(1, 4.8, 0, 0, 0, 0.09)
			g[8] = CFrame.new(0.5 * sin(T * 0.62), 0.18 * math.abs(sin(T * 2.3)), 0) * um(-4.6, 1, 0, 0, 0, 0.07 * sin(T * 1.15))
			g[9] = CFrame.new(0.5 * sin(T * 0.57 + 2), 0.18 * math.abs(sin(T * 2.1 + 1)), 0) * um(4.5, 1, 0, 0, 0, 0.07 * sin(T * 1.05 + 1))
		end }
	end,
	tdm = function(_)
		local l: { Teil } = {}
		local A, B = {} :: { Teil }, {} :: { Teil }
		local rot, blau = rgb(196, 46, 42), rgb(44, 92, 220)
		roboter(A, 1, -2.75, 0.7, 0, 1.55, rot, rgb(70, 32, 36), rgb(255, 160, 130))
		roboter(B, 7, 2.75, 0.7, 0, 1.55, blau, rgb(34, 42, 74), rgb(150, 200, 255))
		-- abwechselnd, damit auch „Mittel“ und „Niedrig“ beide zeigen
		for i, k in { { 1, 1 }, { 2, 1 }, { 1, 2 }, { 2, 2 }, { 1, 3 }, { 2, 3 }, { 1, 4 }, { 2, 4 }, { 1, 5 }, { 2, 5 }, { 1, 7 }, { 2, 6 } } do l[i] = (if k[1] == 1 then A else B)[k[2]] end
		table.insert(l, { "b", 13, -1.2, 6, -1.5, 3.2, 0.55, 0.55, 22, "m", rgb(70, 76, 92) })
		table.insert(l, { "b", 14, 1.2, 6, -1.1, 3.2, 0.55, 0.55, -22, "m", rgb(92, 72, 76) })
		kanten(l, 1, 4, Color3.new(), 0.3)
		for i, f in { rgb(255, 84, 70), rgb(90, 150, 255), rgb(255, 84, 70), rgb(90, 150, 255) } do l[14 + i][11] = f end
		return { teile = l, glieder = 14, bewegen = function(T, leb, g)
			local m = 0.45 + 0.55 * leb
			-- Sie drängen gegeneinander: mal gibt der eine nach, mal der andere
			local druck = 0.34 * sin(T * 0.83) * m + 0.1 * sin(T * 2.07)
			for s = 0, 1 do
				local v = if s == 0 then -1 else 1
				local r = CFrame.new(druck, 0.07 * sin(T * 2.2 + s * 2) * m, 0) * um(v * 2.75, 0.7, 0, 0, v * 0.5, v * (0.1 + 0.03 * sin(T * 0.83 + s)))
				local n = s * 6
				g[n + 1] = r
				g[n + 2] = r * um(v * 2.75, 7.2, 0, 0, v * 0.12 * sin(T * 0.7 + s), v * 0.06)
				g[n + 3] = r * um(v * 2.75 - 2, 6.4, 0, 1.1, 0, 0.3)
				g[n + 4] = r * um(v * 2.75 + 2, 6.4, 0, 1.1, 0, -0.3)
				g[n + 5] = CFrame.new(druck * 0.4, 0, 0) * um(v * 2.75, 4, 0, 0, v * 0.5, v * 0.05 - 0.16)
				g[n + 6] = CFrame.new(druck * 0.4, 0, 0) * um(v * 2.75, 4, 0, 0, v * 0.5, v * 0.05 + 0.16)
				g[13 + s] = CFrame.new(druck * 1.1, 0.12 * sin(T * 2.07 + s), 0) * um(v * 1.2, 6, 0, 0, 0, v * 0.05 * sin(T * 1.6 + s))
			end
		end }
	end,
	gg = function(st)
		local stahl, messing, griff = rgb(122, 120, 128), rgb(226, 174, 72), rgb(104, 62, 36)
		local l: { Teil } = {
			{ "b", 1, 0.5, 10, 0, 3.4, 1.9, 1.1, 0, "m", stahl }, -- Rahmen
			{ "q", 1, 4, 10.55, 0, 4.8, 0.95, 0.95, 0, "m", rgb(146, 144, 154) }, -- Lauf
			{ "b", 1, -1.9, 7.6, 0, 1.45, 3.6, 1, -20, "g", griff },
			{ "q", 2, 0.7, 10, 0, 2.1, 2.3, 2.3, 0, "m", rgb(168, 164, 172) }, -- Trommel
			{ "b", 1, 3.6, 11.15, 0, 5.2, 0.32, 0.4, 0, "m", rgb(78, 76, 84) }, -- Schiene
			{ "q", 3, 0, 9.4, 0, 1.7, 0.66, 0.66, 0, "m", messing }, { "q", 4, 0, 9.4, 0, 1.7, 0.66, 0.66, 0, "m", messing },
			{ "b", 1, 0.5, 10, 0.15, 3.8, 2.3, 0.5, 0, "r", st.glut },
			{ "q", 1, 4.05, 10.6, 0.2, 5.1, 1.25, 1.25, 0, "r", st.glut },
			{ "b", 1, -1.95, 7.6, 0.15, 1.8, 3.9, 0.5, -20, "r", st.glut },
			{ "b", 1, 0.1, 8.6, 0, 1.5, 0.28, 0.35, 0, "m", stahl }, { "b", 1, 0.85, 9, 0, 0.28, 0.9, 0.35, 0, "m", stahl }, -- Abzugsbügel
			{ "k", 1, -1.5, 11.3, 0, 0.9, 0.9, 0.4, 0, "m", stahl }, -- Hahn
			{ "q", 5, 0, 9.4, 0, 1.7, 0.66, 0.66, 0, "m", messing }, { "q", 6, 0, 9.4, 0, 1.7, 0.66, 0.66, 0, "m", messing },
			{ "e", 3, 1, 9.4, 0, 1.1, 0.62, 0.62, 0, "m", rgb(196, 104, 62) }, { "e", 4, 1, 9.4, 0, 1.1, 0.62, 0.62, 0, "m", rgb(196, 104, 62) }, { "e", 5, 1, 9.4, 0, 1.1, 0.62, 0.62, 0, "m", rgb(196, 104, 62) },
		}
		return { teile = l, glieder = 6, bewegen = function(T, leb, g)
			local m = 0.4 + 0.6 * leb
			local r = CFrame.new(-1.1, 0.4 * sin(T * 0.8) * m, -0.5) * um(1, 9.6, 0, 0.1 * sin(T * 0.47), 0.62 * sin(T * 0.41) * m, 0.1 + 0.07 * sin(T * 0.63))
			g[1] = r
			g[2] = r * um(0.7, 10, 0, T * 0.9, 0, 0)
			for i = 1, 4 do -- die Patronen kreisen, vorn größer als hinten
				local w = T * 0.55 + i * PI / 2
				g[2 + i] = CFrame.new(4.6 * cos(w), 1.1 * sin(w * 1 + i) - 0.5, -0.9 + 1.2 * sin(w)) * um(0, 9.4, 0, 0, -w - PI / 2, 0.35)
			end
		end }
	end,
	bz = function(st)
		local l: { Teil } = {}
		local haut, dunkel = rgb(196, 226, 246), rgb(64, 104, 158)
		local function t(form: string, g: number, x: number, y: number, z: number, b: number, h: number, d: number, stoff: string, f: Color3) table.insert(l, { form, g, x, y, z, b, h, d, 0, stoff, f }) end
		t("b", 1, 0, 7.5, 0, 2, 3.5, 2.4, "m", haut)
		t("b", 2, 0.1, 10.7, 0, 2.3, 2.2, 2.3, "m", haut:Lerp(Color3.new(1, 1, 1), 0.3))
		t("b", 5, 0, 4.7, -0.7, 1.35, 2.7, 1.1, "g", dunkel) -- Oberschenkel vorn
		t("b", 6, 0, 4.7, 0.7, 1.35, 2.7, 1.1, "g", dunkel)
		t("b", 7, 0, 2.3, -0.7, 1.1, 2.7, 1, "g", haut:Lerp(dunkel, 0.4)) -- Schienbein vorn
		t("b", 8, 0, 2.3, 0.7, 1.1, 2.7, 1, "g", haut:Lerp(dunkel, 0.4))
		t("b", 3, 0, 7.6, -1.5, 1.05, 3, 0.9, "g", dunkel)
		t("b", 2, 1.22, 10.8, 0, 0.16, 0.6, 1.9, "l", rgb(150, 240, 255))
		t("b", 4, 0, 7.6, 1.5, 1.05, 3, 0.9, "g", dunkel)
		t("b", 9, 0, 6.6, -1.5, 0.9, 2.3, 0.85, "g", haut:Lerp(dunkel, 0.4)) -- Unterarm vorn
		t("b", 1, -0.15, 7.6, 0.7, 2.45, 3.95, 0.7, "r", st.glut)
		t("b", 2, 0, 10.8, 0.7, 2.75, 2.65, 0.7, "r", st.glut)
		for i = 1, 2 do -- zwei blasse Bilder von eben, hinter ihm
			t("b", 9 + i, -1.9 * i, 7.5, 0.9, 1.9, 3.4, 0.5, "d", st.himmel[2]:Lerp(st.glut, 0.3))
			t("b", 9 + i, -1.9 * i + 0.1, 10.5, 0.9, 2, 2, 0.5, "d", st.himmel[2]:Lerp(st.glut, 0.3))
			t("b", 9 + i, -1.9 * i - 0.6, 3.9, 0.9, 1.2, 4, 0.5, "d", st.himmel[2]:Lerp(st.glut, 0.3))
		end
		return { teile = l, glieder = 11, bewegen = function(T, leb, g)
			local w = T * (4.6 + 0 * leb) -- ein Schritt gut alle 0,7 s
			local r = CFrame.new(0.6, 0.35 * math.abs(sin(w)) - 0.1, 0) * um(0, 6, 0, 0, 0.42 + 0.1 * sin(w), -0.3)
			g[1] = r
			g[2] = r * um(0, 9.5, 0, 0, -0.08 * sin(w), 0.16)
			for i = 0, 1 do
				local p = w + i * PI
				local hueft = r * um(0, 5.9, 0, 0, 0, 0.25 + 0.95 * sin(p))
				g[5 + i] = hueft
				g[7 + i] = hueft * um(0, 3.5, 0, 0, 0, -0.75 - 0.7 * cos(p)) -- das Knie beugt sich nach hinten
				local schulter = r * um(0, 9, 0, 0, 0, 0.1 - 0.95 * sin(p))
				g[3 + i] = schulter
				if i == 0 then g[9] = schulter * um(0, 6.6, 0, 0, 0, 1.25) * CFrame.new(0, -0.9, 0) end
			end
			for i = 1, 2 do g[9 + i] = CFrame.new(0.5 - 0.5 * i * (0.5 + 0.5 * sin(w * 0.5 - i * 0.7)), 0.3 * math.abs(sin(w - i * 0.5)), 0) * um(-1.9 * i, 6, 0, 0, 0, -0.3) end
		end }
	end,
	kl = function(st)
		local l: { Teil } = {}
		roboter(l, 1, 0, 2, 0, 1.55, rgb(112, 78, 158), rgb(50, 38, 78), rgb(226, 170, 255))
		table.insert(l, { "e", 7, 0, 12.6, -0.6, 2.3, 2.3, 2.3, 0, "l", rgb(206, 120, 255) }) -- die Kraftkugel über den Händen
		kanten(l, 1, 2, st.glut, 0.32)
		for i = 1, 4 do -- Kristalle: zwei Keile Rücken an Rücken
			table.insert(l, { "k", 7 + i, -0.3, 9, 0, 0.62, 2.1, 0.7, 0, "g", if i % 2 == 0 then rgb(150, 226, 255) else rgb(214, 130, 255) })
			table.insert(l, { "j", 7 + i, 0.3, 9, 0, 0.62, 2.1, 0.7, 0, "g", if i % 2 == 0 then rgb(110, 190, 240) else rgb(176, 92, 236) })
		end
		return { teile = l, glieder = 11, bewegen = function(T, leb, g)
			local m = 0.45 + 0.55 * leb
			local r = CFrame.new(0, 0.55 * sin(T * 0.9) * m, 0) * um(0, 6, 0, 0.04 * sin(T * 0.6), 0.2 * sin(T * 0.37), 0.03 * sin(T * 0.71))
			g[1] = r
			g[2] = r * um(0, 8.4, 0, 0.16, 0.14 * sin(T * 0.5 + 1), 0)
			g[3] = r * um(-2, 7.9, 0, 0, 0, -2.5 - 0.1 * sin(T * 0.9)) -- beide Arme nach oben, zur Kugel
			g[4] = r * um(2, 7.9, 0, 0, 0, 2.5 + 0.1 * sin(T * 0.9))
			g[5] = r * um(-0.8, 5.2, 0, 0.3, 0, -0.1 + 0.06 * sin(T * 0.9 - 0.8))
			g[6] = r * um(0.8, 5.2, 0, 0.15, 0, 0.1 - 0.06 * sin(T * 0.9 - 1.2))
			g[7] = CFrame.new(0, 0.55 * sin(T * 0.9 - 0.35) * m, 0) * um(0, 12.6, -0.6, T * 0.6, T, 0)
			for i = 1, 4 do
				local w = T * 0.62 + i * PI / 2
				g[7 + i] = CFrame.new(4.3 * cos(w), 1.7 * sin(w * 1.5 + i) * m + 1, -0.5 + 1.3 * sin(w)) * um(0, 9, 0, 0, T * 1.3 + i, 0.28 * sin(T * 0.8 + i))
			end
		end }
	end,
	rk = function(st)
		local huelle, rot, duese = rgb(206, 204, 208), rgb(208, 70, 34), rgb(66, 62, 68)
		local l: { Teil } = {
			{ "h", 1, 0, 10.4, 0, 2.5, 6.6, 2.5, 0, "m", huelle }, -- Rumpf
			{ "e", 1, 0, 13.7, 0, 2.5, 6.2, 2.5, 0, "m", rot }, -- Spitze
			{ "k", 1, -1.95, 8.1, 0, 1.7, 3.1, 0.34, 0, "m", rot }, { "j", 1, 1.95, 8.1, 0, 1.7, 3.1, 0.34, 0, "m", rot }, -- Flossen
			{ "h", 1, 0, 6.75, 0, 1.7, 1, 1.7, 0, "m", duese },
			{ "b", 1, 0, 8, -1.5, 0.34, 2.9, 1.3, 0, "m", rot }, -- Flosse nach vorn
			{ "o", 1, 0, 11.9, -1.22, 1.15, 1.15, 0.3, 0, "l", rgb(255, 190, 96) }, -- Bullauge
			{ "h", 2, 0, 10.5, 0.45, 2.95, 7, 2.3, 0, "r", st.glut }, -- Gegenlicht am Rumpf …
			{ "e", 2, 0, 13.8, 0.45, 2.95, 6.7, 2.3, 0, "r", st.glut }, -- … an der Spitze …
			{ "k", 2, -2.1, 8.15, 0.3, 2, 3.5, 0.2, 0, "r", st.glut }, { "j", 2, 2.1, 8.15, 0.3, 2, 3.5, 0.2, 0, "r", st.glut }, -- … und an den Flossen
			{ "h", 1, 0, 9.5, 0, 2.58, 0.5, 2.58, 0, "m", rot }, { "h", 1, 0, 13.2, 0, 2.62, 0.34, 2.62, 0, "m", duese }, -- Ringe
			{ "o", 1, 0, 11.9, -1.16, 1.6, 1.6, 0.3, 0, "m", duese }, -- Fassung des Bullauges
			{ "h", 1, -1.62, 9, -0.5, 0.8, 3.4, 0.8, 0, "m", huelle }, { "h", 1, 1.62, 9, -0.5, 0.8, 3.4, 0.8, 0, "m", huelle }, -- Hilfsraketen
			{ "e", 1, -1.62, 10.7, -0.5, 0.8, 1.7, 0.8, 0, "m", rot }, { "e", 1, 1.62, 10.7, -0.5, 0.8, 1.7, 0.8, 0, "m", rot },
		}
		return { teile = l, glieder = 2, strahl = { 1, V(0, 10.4, 0), V(0, -0.6, 0), 3.6, 4.6, V(0, 6.3, 0) }, bewegen = function(T, leb, g)
			local m = 0.4 + 0.6 * leb
			-- Sie steht auf ihrem Strahl: steigt, sackt, steigt – und der Schub rüttelt an ihr (drei schnelle Wellen, die sich nie gleich überlagern)
			local z = 0.028 * (0.4 + 0.6 * leb)
			local steht = CFrame.new(0.16 * sin(T * 0.61) + z * (sin(T * 31) + sin(T * 43.7)), 0.5 * sin(T * 0.74) * m + 0.12 * sin(T * 1.9) + z * sin(T * 37.3), 0)
				* um(0, 7, 0, 0.03 * sin(T * 0.5), 0, 0.035 * sin(T * 0.83) * m + 0.005 * sin(T * 29))
			g[1] = steht * CFrame.Angles(0, 0.34 * sin(T * 0.39), 0) -- wiegt sich um ihre Achse: So sieht man, dass sie rund ist
			g[2] = steht -- die Lichtkante bleibt hinter ihr
		end }
	end,
	zm = function(st)
		local l: { Teil } = {}
		roboter(l, 1, -0.4, 0.7, -0.5, 1.9, rgb(104, 122, 74), rgb(52, 58, 44), rgb(236, 255, 120))
		kanten(l, 1, 1, st.glut, 0.36)
		for i, q in { { 3.9, 1.3, rgb(86, 104, 66) }, { -4.2, 1.15, rgb(76, 94, 60) } } :: { any } do
			local h: { Teil } = {}
			roboter(h, 1 + i * 6, q[1], 1, 0.6, q[2], q[3], rgb(44, 52, 38), rgb(214, 255, 90))
			for _, k in if i == 1 then { 1, 2, 5, 6, 7 } else { 1, 2, 5, 6 } do table.insert(l, h[k]) end
		end
		kanten(l, 2, 1, st.glut, 0.34)
		return { teile = l, glieder = 18, bewegen = function(T, leb, g)
			local m = 0.5 + 0.5 * leb
			for i = 0, 2 do
				local x, gr = ({ -0.4, 3.9, -4.2 })[i + 1], ({ 1.9, 1.3, 1.15 })[i + 1]
				local y = if i == 0 then 0.7 else 1
				local w = T * (1.25 - i * 0.14) + i * 2.1
				local n = i * 6
				-- Schwerer Gang: Das Gewicht fällt von einem Bein aufs andere, der Oberkörper hinkt nach
				local r = CFrame.new(0.42 * sin(w) * m, -0.16 * math.abs(cos(w)), 0) * um(x, y, 0, 0.1 + 0.05 * sin(w * 2), 0.16 * sin(w + 0.8), 0.085 * sin(w - 0.5) * m + 0.03)
				g[n + 1] = r
				g[n + 2] = r * um(x, y + 4.1 * gr, 0, 0.22 + 0.06 * sin(w * 0.9), 0.1 * sin(T * 0.6 + i), -0.26 + 0.14 * sin(w - 1.1)) -- der Kopf hängt schief
				g[n + 3] = r * um(x - 1.28 * gr, y + 3.8 * gr, 0, 1.75 + 0.16 * sin(w + 0.4), 0, -0.34) -- Arme greifen nach vorn
				g[n + 4] = r * um(x + 1.28 * gr, y + 3.8 * gr, 0, 1.3 + 0.22 * sin(w + 1.9), 0, 0.42)
				g[n + 5] = CFrame.new(0.2 * sin(w) * m, 0.34 * math.max(0, sin(w)) * m, 0) * um(x, y + 2 * gr, 0, 0.16 * math.max(0, sin(w)), 0, -0.07)
				g[n + 6] = CFrame.new(0.2 * sin(w) * m, 0.34 * math.max(0, -sin(w)) * m, 0) * um(x, y + 2 * gr, 0, 0.16 * math.max(0, -sin(w)), 0, 0.07)
			end
		end }
	end,
}
PO.BAU = BAU

local FORM = { b = Enum.PartType.Block, k = Enum.PartType.Wedge, j = Enum.PartType.Wedge, o = Enum.PartType.Cylinder, h = Enum.PartType.Cylinder, q = Enum.PartType.Cylinder, e = Enum.PartType.Block } :: { [string]: Enum.PartType }
-- Maße und eigene Drehung eines Teils (Keile und Walzen liegen in Roblox anders herum)
local function form(q: Teil): (Vector3, CFrame)
	local f, b, h, d = q[1], q[6], q[7], q[8]
	local z = CFrame.Angles(0, 0, math.rad(q[9]))
	if f == "o" then return V(d, h, b), z * CFrame.Angles(0, PI / 2, 0) end
	if f == "h" then return V(h, b, d), z * CFrame.Angles(0, 0, PI / 2) end
	if f == "k" then return V(d, h, b), z * CFrame.Angles(0, PI / 2, 0) end
	if f == "j" then return V(d, h, b), z * CFrame.Angles(0, -PI / 2, 0) end
	return V(b, h, d), z
end

-- Stellt das Motiv einer Spielart auf. alt: das vorige (wird weggeräumt)
function PO.bauen(modus: string, st: ST.Stoff, stufe: number, o: Instance, alt: Stand?): Stand
	if alt then
		for _, x in alt.stuecke do x.t:Destroy() end
		if alt.strahl then alt.strahl:Destroy() end
	end
	local m = (BAU[modus] or BAU.dm)(st)
	local s: Stand = { stuecke = {}, strahl = nil, duese = nil, art = if BAU[modus] then modus else "dm", g = table.create(m.glieder, NULL), seite = -1, bewegen = m.bewegen }
	for i = 1, math.min(#m.teile, PO.MENGE[stufe]) do
		local q = m.teile[i]
		local t = Instance.new("Part")
		t.Name = "Motiv"
		t.Anchored, t.CanCollide, t.CanQuery, t.CanTouch, t.CastShadow = true, false, false, false, false
		t.TopSurface, t.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		local mass, dreh = form(q)
		t.Shape, t.Size = FORM[q[1]], mass
		if q[1] == "e" then -- Ei: eine Kugel, in die Länge gezogen
			local n = Instance.new("SpecialMesh")
			n.MeshType = Enum.MeshType.Sphere
			n.Parent = t
		end
		local stoff, f = q[10], q[11] :: Color3
		if stoff == "l" then t.Material, t.Color = Enum.Material.Neon, f
		elseif stoff == "r" then t.Material, t.Color = Enum.Material.Neon, f:Lerp(st.kante, 0.35):Lerp(Color3.new(), 0.12)
		elseif stoff == "d" then t.Material, t.Color, t.Transparency = Enum.Material.Neon, f:Lerp(st.schatten, 0.35), 0.3
		else t.Material, t.Color, t.Reflectance = if stoff == "m" then Enum.Material.Metal else Enum.Material.SmoothPlastic, f, if stoff == "m" then 0.06 else 0 end
		t.Parent = o
		table.insert(s.stuecke, { t = t, glied = q[2], lage = CFrame.new(q[3], q[4], q[5] + PO.VOR) * dreh, teil = q, mass = mass })
	end
	local y = m.strahl
	local an = s.stuecke[1]
	if y and an and stufe >= 2 then -- Feuerstrahl: hängt am Rumpf und wandert mit ihm
		local b = Instance.new("Beam")
		b.Name = "Motivstrahl"
		local hin = an.lage:Inverse()
		for k = 1, 2 do
			local a = Instance.new("Attachment")
			a.CFrame = hin * CFrame.new(y[1 + k]) * CFrame.fromMatrix(V(), V(0, -1, 0), V(1, 0, 0))
			a.Parent = an.t
			if k == 1 then
				local d = Instance.new("Attachment") -- hier kommt das Feuer heraus (Portalstoff: Triebwerk)
				d.Name, d.CFrame, d.Parent = "Duese", hin * CFrame.new(y[6]), an.t
				s.duese = d
			end
			if k == 1 then b.Attachment0 = a else b.Attachment1 = a end
		end
		b.Width0, b.Width1, b.FaceCamera, b.Segments = y[4], y[5], true, 5
		b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = ST.FLECK, Enum.TextureMode.Stretch, 1, 0 -- ein länglicher Schein, am hellsten gleich unter der Düse
		b.Color = ST.farben(st.himmel[3], st.himmel[3]:Lerp(st.kante, 0.35), st.kante)
		b.Transparency = ST.reihe(0, 0, 1, 0.1)
		b.LightEmission, b.LightInfluence, b.Brightness, b.ZOffset = 1, 0, 1.5, 0
		b.Parent = an.t
		s.strahl = b
	end
	return s
end

-- Ein Bild weiter. zeit: Uhr des Portals, leb: 1 = ganz lebhaft, lage: Blickseite, x, y: so weit rückt es gegen den Blick
function PO.bewegen(s: Stand, zeit: number, leb: number, lage: CFrame, x: number, y: number, setzen: (BasePart, CFrame) -> ())
	local g = s.g
	s.bewegen(zeit, leb, g)
	local hier = lage * CFrame.new(x, y, 0)
	for i, c in g do g[i] = hier * c end
	for _, q in s.stuecke do setzen(q.t, g[q.glied] * q.lage) end
	local b = s.strahl
	if b then b.Width1 = 4.4 + 0.5 * sin(zeit * 11.3) + 0.35 * sin(zeit * 17.9) end -- der Strahl atmet mit dem Schub
end

-- Der Betrachter steht auf der anderen Seite (seite −1 vorn, 1 hinten). Das Motiv dreht sich mit ihm; die zwei Heere tauschen dabei die Farbe, damit Rot auf der roten Hälfte des Rahmens bleibt
function PO.wenden(s: Stand, seite: number)
	if s.seite == seite then return end
	s.seite = seite
	if s.art ~= "tdm" then return end
	for i = 1, #s.stuecke - 1, 2 do
		local a, b = s.stuecke[i].t, s.stuecke[i + 1].t
		a.Color, b.Color = b.Color, a.Color
	end
end

function PO.oeffnen(s: Stand, wie: number)
	for _, q in s.stuecke do q.t.LocalTransparencyModifier = wie end
	if s.strahl then s.strahl.LocalTransparencyModifier = wie end
end
return PO
