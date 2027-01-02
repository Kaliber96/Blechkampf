--!strict
-- Wandbau (25.12.): Bausteine für die Wände von Karten mit neuem Aussehen – Sockel, Deckschienen, Leitung, Handlauf, Stahltür, Leuchte, Steigrohre. Daraus setzt
-- jede Kartengruppe in ihrer eigenen Datei ihren Stil zusammen (Wandpolar, Wandneon, Wandrost, Wandstadt), Mauerwerk.luau sammelt die Stile ein und baut.
-- Mauerwerk.luau reicht sein Werkzeug herein (Werkzeug, unten): Stifte, Farben, Zufall und die vorhandenen Dinge. Hier hängt nichts an einer bestimmten Karte.
local WB = {}
WB.ROHR, WB.PRITSCHE = 8.3, 9.35 -- so hoch laufen Heizrohr und Kabelpritsche

export type Malt = (x: number, y: number, b: number, h: number) -> () -- malt ein Ding: Mitte und Platz
export type Rechteck = { number } -- x0, y0, x1, y1; bei dem, was davor steht, noch: um so viel ist es größer eingetragen, so weit ragt es heraus, wo es in der Höhe der Leitung anfängt und aufhört, und wie weit seine Rückseite von der Wand weg ist
export type Flaeche = {
	cf: CFrame, -- Ursprung auf der Wand in Höhe 0, +X nach rechts (von vorn gesehen), +Y nach oben, +Z nach draußen
	x0: number, x1: number, y0: number, y1: number,
	farbe: Color3, stoff: Enum.Material,
	luft: number, -- so weit darf hier noch etwas abstehen
	davor: { Rechteck }, -- was schon an der Wand hängt oder davor steht
	felder: { Rechteck }, -- freie Stellen, große zuerst
	hat: { [string]: boolean }, -- was hier schon hängt, kommt nicht noch einmal
	wert: number, saat: number,
	ecke0: boolean?, ecke1: boolean?, -- hier hört die Wand ganz auf (nicht nur dieses Stück davon)
	linien: boolean?, -- hat schon Fugen oder Tafeln
	sockel: { { number } }?, -- von, bis: so weit reicht ihr hoher Sockel (nur bei neuem Aussehen)
}
-- f malt; b/h so viel Platz braucht es mindestens, B/H mehr nutzt es nicht. boden: beginnt am Sockel.
export type Ding = { n: string, f: Malt, b: number, h: number, B: number, H: number, boden: boolean?, oft: number? }
export type Welt = { linien: (() -> ())?, dinge: { Ding } }
-- So sehen die Wände einer Karte aus. welt = Mauern und Häuser, haus = Wände aus Holz, nach = eigene Wahl für andere Baustoffe (gilt zuerst).
-- leitung läuft an allen Wänden entlang, nachdem jede ihre Tafeln hat; zuletzt kommt, wenn noch Vorrat da ist
export type Aussehen = { leitung: (() -> ())?, zuletzt: (() -> ())?, welt: Welt, haus: Welt, nach: { [Enum.Material]: Welt }?, kanten: boolean? } -- kanten: Mauerwerk rückt Kanten auseinander, die zufällig in einer Ebene liegen

export type Pinsel = (x: number, y: number, b: number, h: number, t: number, f: Color3, mat: Enum.Material?, rz: number?, vor: number?) -> Part
export type Werkzeug = {
	-- was gerade gilt (immer frisch holen: Die Fläche wechselt mit jeder Wand)
	flaeche: () -> Flaeche, nimm: (f: Flaeche) -> (), stufe: () -> number,
	stoff: (wofuer: string?) -> (), -- alles, was danach entsteht, bekommt den Stoff mauerwerk.stoffe[wofuer] der Karte; nil = wieder keinen
	kurz: (laenge: number) -> (), -- linie() lässt kürzere Stücke weg (üblich 0,5; danach zurückstellen)
	rinn: () -> number, -- so dick sind Schlieren
	gelegt: () -> (), -- zählt Wände mit Leitung
	-- Zufall mit festem Anfang je Wand
	z: () -> number, wahl: (l: { any }) -> any,
	dunkler: (f: Color3, x: number) -> Color3, heller: (f: Color3, x: number) -> Color3,
	-- Stifte: Platte (Mitte, Breite, Höhe, Dicke, Farbe, Stoff, Drehung, Abstand der Rückseite von der Wand), Scheibe, Rohr senkrecht und waagerecht, Stab, Dreiecke …
	k: Pinsel,
	rund: (x: number, y: number, d: number, t: number, f: Color3, mat: Enum.Material?, vor: number?) -> Part,
	rohr: (x: number, y0: number, y1: number, d: number, f: Color3, mat: Enum.Material?, vor: number?) -> Part,
	liegt: (y: number, x0: number, x1: number, d: number, f: Color3, mat: Enum.Material?, vor: number?) -> Part,
	stab: (xa: number, ya: number, xb: number, yb: number, dick: number, t: number, f: Color3, mat: Enum.Material?, vor: number?) -> Part,
	dreieck: (x: number, y: number, richtung: number, lang: number, hoch: number, t: number, f: Color3, mat: Enum.Material?, vor: number?) -> Part,
	ring: (x: number, y: number, r: number, dick: number, t: number, f: Color3, n: number, mat: Enum.Material?, vor: number?) -> (),
	nieten: (x: number, y: number, b: number, h: number, g: number, f: Color3, vor: number) -> (),
	schlieren: (x: number, y: number, b: number, n: number, tief: number, f: Color3) -> (), -- Laufspuren von Rost und Regen
	linie: (quer: boolean, wo: number, dick: number, t: number, f: Color3, mat: Enum.Material?, von: number?, bis: number?) -> (), -- über die ganze Wand, mit Lücken an allem davor
	spalten: (abstand: number, tu: (x: number, i: number) -> ()) -> (), reihen: (ab: number, abstand: number, tu: (y: number, i: number) -> ()) -> (),
	frei: (x0: number, y0: number, x1: number, y1: number) -> boolean, unten: () -> number,
	freieFelder: (ganz: Rechteck, davor: { Rechteck }) -> { Rechteck },
	-- vorhandene Dinge (Name → fertiger Eintrag) und Macher mit eigenen Farben
	dinge: { [string]: Ding },
	malt: { [string]: Malt },
	rohre: (farben: { Color3 }, leuchtet: Color3?, rad: Color3?) -> Malt,
	aufgerissen: (farben: { Color3 }) -> Malt,
	farben: { [string]: Color3 },
}

export type Leitung = {
	nur: { [Enum.Material]: boolean }?, -- nur an Wänden aus diesem Stoff (sonst nur Metal)
	farbe: Color3?, rost: Color3?, -- Rohr und das dünne Rohr darunter
	stahl: Color3?, -- Pritsche, Halter und Schellen (sonst bläulicher Stahl)
	auflage: Color3?, auflageStoff: Enum.Material?, -- was oben auf dem Rohr liegt (Schnee, Staub); ohne Angabe nichts
}
export type Tafeln = {
	farbe: Color3, deckt: number?, -- Anstrich des Sockels und wie stark er die Wandfarbe überdeckt (0,8)
	hoch: number?, -- Höhe des Sockels (3)
	stoff: Enum.Material?, leiste: Color3?, -- Material von Sockel, Schienen und Leisten (Metal); Farbe der Scheuerleiste (dunkle Wandfarbe)
	schienen: boolean?, abstand: number?, -- senkrechte Deckschienen: false = keine; Abstand (7,8)
}
export type Handlauf = { nur: { [Enum.Material]: boolean }?, farbe: Color3?, stoff: Enum.Material?, hoch: number? }

local METALL, HOLZ, NEON, GLATT = Enum.Material.Metal, Enum.Material.Wood, Enum.Material.Neon, Enum.Material.SmoothPlastic
local NUR_BLECH: { [Enum.Material]: boolean } = { [METALL] = true }
local c = Color3.fromRGB
local GRAU, WARM, HANDHOLZ = c(150, 152, 150), c(255, 206, 140), c(112, 84, 64)

function WB.neu(w: Werkzeug)
	local B = {}
	B.SOCKEL_H, B.HANDLAUF = 3, 3.36
	local ROHR, PRITSCHE = WB.ROHR, WB.PRITSCHE
	local TRASSE_U, TRASSE_O = 7.55, 9.75 -- diesen Streifen braucht die Leitung
	local k, rund, rohr, liegt, linie, spalten, frei, unten, freieFelder = w.k, w.rund, w.rohr, w.liegt, w.linie, w.spalten, w.frei, w.unten, w.freieFelder
	local z, wahl, dunkler = w.z, w.wahl, w.dunkler
	local STAHL, DUNKEL, ROST = w.farben.STAHL, w.farben.DUNKEL, w.farben.ROST

	-- Leitung in einer Linie rundherum: Heizrohr, Kabelpritsche, Halter. „Mittel“ bekommt nur Rohr und Halter
	local enden: { { f: Flaeche, farbe: Color3, x: number, o: Vector3 } } = {} -- hier geht ein Rohr am Rand seines Mauerstücks weiter, wenn das Nachbarstück auch eins hat
	function B.leitung(o: Leitung?): () -> ()
		local p: Leitung = o or {}
		local nur, farbe, rost0, auflage = p.nur or NUR_BLECH, p.farbe or GRAU, p.rost or ROST, p.auflage
		local STAHL = p.stahl or STAHL
		return function()
			local F, stufe = w.flaeche(), w.stufe()
			if not nur[F.stoff] or F.y1 < 9.9 or F.x1 - F.x0 < 5 or F.luft < 0.54 then return end -- (sitzt die Platte zu weit vor, stünde das Rohr zu weit ab)
			-- Was im Weg steht: von, bis und wie weit das Rohr noch hinein muss, damit es daran anliegt (−1: Dort steht nichts in seiner Höhe, es biegt in die Wand ab)
			local zu: { { number } } = { { F.x1, F.x1, if F.ecke1 then -1 else 0, 0 } }
			for _, r in F.davor do
				if r[2] < TRASSE_O and r[4] > 7.7 then
					local rand = r[5] or 0
					local von, bis = r[7], r[8]
					local dran = von and bis and r[2] + rand < ROHR - 0.45 and r[4] - rand > ROHR + 0.2
					table.insert(zu, { r[1], r[3], if dran and von then von - r[1] + 0.03 else -1, if dran and bis then r[3] - bis + 0.03 else -1 })
				end
			end
			table.sort(zu, function(p: { number }, q: { number }) return p[1] < q[1] end)
			local rost = F.farbe:Lerp(rost0, 0.55)
			local neu: { Rechteck } = {}
			local viel = stufe >= 3
			local function stueck(a: number, b: number, links: number, rechts: number)
				if b - a < 3.2 then return end
				local m, l = (a + b) / 2, b - a
				w.stoff("rohr")
				liegt(ROHR, if links < 0 then a + 0.2 else a - links, if rechts < 0 then b - 0.2 else b + rechts, 0.4, farbe, METALL, 0.1)
				w.stoff(nil)
				if links < 0 then rund(a + 0.23, ROHR, 0.46, 0.54, farbe, METALL) end
				if rechts < 0 then rund(b - 0.23, ROHR, 0.46, 0.54, farbe, METALL) end
				if links == 0 and a == F.x0 then table.insert(enden, { f = F, farbe = farbe, x = a + 0.2, o = (F.cf * CFrame.new(a, ROHR, 0)).Position }) end
				if rechts == 0 and b == F.x1 then table.insert(enden, { f = F, farbe = farbe, x = b - 0.2, o = (F.cf * CFrame.new(b, ROHR, 0)).Position }) end
				if viel then
					k(m, PRITSCHE, l, 0.26, 0.05, dunkler(STAHL, 0.3), METALL, nil, 0.34)
					k(m, PRITSCHE - 0.1, l, 0.05, 0.3, dunkler(STAHL, 0.3), METALL, nil, 0.04)
					liegt(ROHR - 0.42, a - math.max(0, links), b + math.max(0, rechts), 0.2, rost, METALL, 0.1)
					liegt(PRITSCHE + 0.03, a, b, 0.2, DUNKEL, GLATT, 0.12)
					if auflage then k(m, ROHR + 0.235, l - 0.5, 0.09, 0.3, auflage, p.auflageStoff or F.stoff, nil, 0.15) end -- Schnee liegt auf dem Rohr, deutlich höher als die Schellen: sonst flackerte es
				end
				-- Halter in festem Abstand, unter manchem läuft Rost herunter
				local n = math.max(1, math.floor(l / (if viel then 5.5 else 10) + 0.5))
				for i = 1, n do
					local x = a + (i - 0.5) * l / n
					k(x, (ROHR + PRITSCHE) / 2 - 0.2, 0.22, PRITSCHE - ROHR + 0.7, 0.09, dunkler(STAHL, 0.45), METALL)
					if viel then
						k(x, ROHR, 0.18, 0.5, 0.5, dunkler(STAHL, 0.2), METALL, nil, 0.05)
						if z() < 0.35 then
							local rb, rh = 0.16 + z() * 0.14, 1.1 + z() * 0.5
							if frei(x + 0.02 - rb / 2, ROHR - 1.25 - rh / 2, x + 0.02 + rb / 2, ROHR - 1.25 + rh / 2) then k(x + 0.02, ROHR - 1.25, rb, rh, w.rinn(), rost) end -- (nicht über Fenster, Bilder und Spielereien)
						end
					end
				end
				-- an einem Ende geht das Rohr zum Boden hinunter
				if viel and l > 7 then
					local x = if z() < 0.5 then a + 0.7 else b - 0.7
					if frei(x - 0.4, F.y0, x + 0.4, 7.4) then
						w.stoff("rohr")
						rohr(x, F.y0, ROHR, 0.34, farbe, METALL, 0.12)
						w.stoff(nil)
						k(x, F.y0 + 0.5, 0.6, 0.16, 0.52, dunkler(STAHL, 0.2), METALL)
						table.insert(neu, { x - 0.5, F.y0, x + 0.5, TRASSE_U + 0.05 })
					end
				end
				table.insert(neu, { a, TRASSE_U, b, TRASSE_O })
			end
			local hier, links = F.x0, if F.ecke0 then -1 else 0
			for _, r in zu do
				if r[1] > hier then stueck(hier, math.min(r[1], F.x1), links, r[3]) end
				if r[2] > hier then hier, links = r[2], r[4] end
			end
			if #neu == 0 then return end
			for _, r in neu do table.insert(F.davor, r) end
			F.felder = freieFelder({ F.x0 + 0.12, F.y0 + 0.1, F.x1 - 0.12, F.y1 - 0.1 }, F.davor)
			w.gelegt()
		end
	end

	-- Fehlt nebenan die Fortsetzung, biegt das Rohr dort in die Wand ab
	function B.abschliessen()
		for i, e in enden do
			local weiterhin = false
			for j, g in enden do
				if i ~= j and (g.o - e.o).Magnitude < 0.9 then weiterhin = true end
			end
			if not weiterhin then
				w.nimm(e.f)
				rund(e.x, ROHR, 0.46, 0.54, e.farbe, METALL)
			end
		end
		table.clear(enden)
	end

	-- Fugen und Flecken zeigt der Stoff der Wand selbst. Dazu kommt nur, was eine Kante bricht: unten ein dunklerer, abgestoßener Sockel bis Hüfthöhe mit
	-- Scheuerleiste und Abschlussprofil, darüber alle paar Studs eine Deckschiene, oben eine Traufleiste. „Mittel“ bekommt nur Sockel und Leiste
	-- Was am Boden vor der Wand steht (Schneemann, Schlitten, Schneehaufen, Pfeiler), verdeckt den Sockel nur: Er läuft dahinter durch. Unter Fenstern und Tafeln
	-- geht er niedriger weiter. So bleiben keine einzelnen grünen Rechtecke stehen
	local function steht(r: Rechteck, u: number): boolean return (r[6] or 0) >= 0.36 and (r[2] < u + 0.9 or (r[9] or 0) > 0.21) end
	local function sockel(p: Tafeln, u: number, kante: Color3)
		local F, stufe = w.flaeche(), w.stufe()
		local SOCKEL_H, mat, leiste = p.hoch or B.SOCKEL_H, p.stoff or METALL, p.leiste or kante
		local davor: { Rechteck } = {}
		local xs = { F.x0, F.x1 }
		for _, r in F.davor do
			if r[2] < u + SOCKEL_H and r[4] > u + 0.1 and not steht(r, u) then
				table.insert(davor, r)
				if r[1] > F.x0 and r[1] < F.x1 then table.insert(xs, r[1]) end
				if r[3] > F.x0 and r[3] < F.x1 then table.insert(xs, r[3]) end
			end
		end
		table.sort(xs)
		-- Stücke mit gleicher Höhe zusammenfassen
		local l: { { number } } = {}
		for i = 1, #xs - 1 do
			local a, b, h = xs[i], xs[i + 1], SOCKEL_H
			if b - a < 0.01 then continue end
			for _, r in davor do
				if r[1] < b - 0.005 and r[3] > a + 0.005 then h = math.min(h, r[2] - u - 0.14) end
			end
			local v = l[#l]
			if v and math.abs(v[3] - h) < 0.05 then v[2] = b else table.insert(l, { a, b, h }) end
		end
		-- kein Stück unter 2 Studs: Es nimmt die Höhe des niedrigeren Nachbarn an, und wo keiner ist, fällt es weg
		local i = 1
		while i <= #l do
			local s = l[i]
			if s[2] - s[1] >= 2 or s[3] < 1 then
				i += 1
				continue
			end
			local v, n = l[i - 1], l[i + 1]
			local w = if v and v[3] >= 1 and v[3] <= s[3] then v elseif n and n[3] >= 1 and n[3] <= s[3] then n else nil
			if w then
				w[1], w[2] = math.min(w[1], s[1]), math.max(w[2], s[2])
				table.remove(l, i)
			else
				s[3] = 0
				i += 1
			end
		end
		local hoch: { { number } } = {}
		F.sockel = hoch
		for _, s in l do
			local a, b, h = s[1], s[2], s[3]
			if h < 1 then continue end
			if h >= SOCKEL_H - 0.05 then table.insert(hoch, { a, b }) end
			w.stoff("sockel")
			k((a + b) / 2, u + h / 2 + 0.02, b - a - 0.04, h - 0.04, 0.05, F.farbe:Lerp(p.farbe, p.deckt or 0.8), mat) -- ein Haar kleiner als Leiste und Profil: Sonst lägen die Enden in einer Ebene
			w.stoff(nil)
			k((a + b) / 2, u + 0.26, b - a - 0.06, 0.52, 0.11, leiste, mat)
			if stufe >= 3 then k((a + b) / 2, u + h + 0.05, b - a - 0.02, 0.13, 0.145, kante, mat) end -- keine Dicke, die auch ein Ding hat: Gleich dick flackerte es
		end
	end
	function B.tafeln(p: Tafeln): () -> ()
		return function()
			local F, stufe = w.flaeche(), w.stufe()
			local mat = p.stoff or METALL
			local u = unten()
			local kante = dunkler(F.farbe, 0.5)
			if F.x1 - F.x0 < 3 or F.y1 < 5 then
				linie(true, u + 0.26, 0.52, 0.12, kante, mat)
				return
			end
			sockel(p, u, kante)
			if stufe < 3 then return end
			w.stoff("schiene")
			if p.schienen ~= false then spalten(p.abstand or 7.8, function(x: number) linie(false, x, 0.34, 0.07, dunkler(F.farbe, 0.18), mat, u + (p.hoch or B.SOCKEL_H) + 0.14, F.y1 - 0.42) end) end
			linie(true, F.y1 - 0.21, 0.4, 0.13, dunkler(F.farbe, 0.3), mat)
			w.stoff(nil)
		end
	end

	-- hölzerner Handlauf an den langen Mauern: genau über dem Sockel, er hört mit ihm auf. Lücken nur dort, wo eine Tür oder ein Rohr davor sitzt
	function B.handlauf(o: Handlauf?): () -> ()
		local p: Handlauf = o or {}
		local nur = p.nur or NUR_BLECH
		return function()
			local F, stufe = w.flaeche(), w.stufe()
			if not nur[F.stoff] or F.x1 - F.x0 < 8 or F.y1 < 9 or stufe < 3 then return end
			local alle = F.davor
			local davor: { Rechteck } = {}
			for _, r in alle do
				if not steht(r, F.y0) then table.insert(davor, r) end
			end
			F.davor = davor
			w.kurz(2)
			w.stoff("holz")
			for _, s in F.sockel or {} do linie(true, p.hoch or B.HANDLAUF, 0.36, 0.2, p.farbe or HANDHOLZ, p.stoff or HOLZ, s[1] + 0.05, s[2] - 0.05) end
			w.stoff(nil)
			w.kurz(0.5)
			F.davor = alle
		end
	end

	-- Senkrechte Rohre enden nie mitten auf der Wand: unten im Boden, oben an der Leitung
	function B.steigrohre(farben: { Color3 }, rad: Color3?, leuchtet: Color3?): Malt
		local BUENDEL = w.rohre(farben, leuchtet, rad)
		return function(x: number, y: number, b: number, h: number)
			local F = w.flaeche()
			local u, o = y - h / 2, y + h / 2
			if u < 2.6 then -- bis zum Boden, oder bis auf den Schnee, der am Fuß der Wand liegt
				local alt = u
				u = F.y0
				for _, r in F.davor do
					if r[1] < x + b / 2 and r[3] > x - b / 2 and r[4] <= alt + 0.05 then u = math.max(u, r[4] - (r[5] or 0)) end
				end
			elseif math.abs(u - TRASSE_O) < 0.35 then
				u = ROHR
			end
			-- nur hohe Wände haben die Leitung: An einer niedrigen steckte das Rohr sonst in der Schneekante des Dachs
			if math.abs(o - TRASSE_U) < 0.35 and F.y1 > TRASSE_O then o = ROHR elseif F.y1 - o < 0.6 then o = F.y1 end
			BUENDEL(x, (u + o) / 2, b, o - u)
		end
	end

	-- Stahltür mit Trittblech, kleinem Fenster und Lampe darüber (nur aufgesetzt, dahinter ist nichts)
	function B.stahltuer(farben: { Color3 }, licht: Color3?): Malt
		return function(x: number, y: number, _b: number, h: number)
			local stufe = w.stufe()
			local u = y - h / 2 + 0.02
			local f: Color3 = wahl(farben)
			k(x, u + 2.95, 3.1, 5.9, 0.17, dunkler(STAHL, 0.45), METALL)
			w.stoff("tuer")
			k(x, u + 2.83, 2.66, 5.54, 0.23, f, METALL)
			w.stoff(nil)
			k(x, u + 0.5, 2.3, 0.8, 0.26, dunkler(f, 0.35), METALL)
			k(x - 0.3, u + 4.2, 0.8, 1, 0.255, c(24, 32, 42), GLATT)
			k(x + 1.02, u + 2.7, 0.12, 0.56, 0.36, STAHL, METALL)
			if stufe >= 3 then
				for _, s in { 1.2, 4.6 } do k(x - 1.3, u + s, 0.18, 0.46, 0.28, dunkler(STAHL, 0.3), METALL) end
				k(x, u + 6.24, 1, 0.12, 0.46, dunkler(STAHL, 0.4), METALL)
				k(x, u + 6.12, 0.76, 0.12, 0.34, licht or WARM, NEON)
			end
		end
	end

	-- Käfigleuchte: warmes kleines Licht mit Schirm
	function B.leuchte(licht: Color3?): Malt
		return function(x: number, y: number, _b: number, h: number)
			local ly = math.max(y, y - h / 2 + 0.8)
			k(x, ly + 0.34, 0.8, 0.1, 0.45, dunkler(STAHL, 0.4), METALL)
			k(x, ly, 0.34, 0.5, 0.3, licht or WARM, NEON, nil, 0.06)
			k(x, ly, 0.5, 0.06, 0.42, DUNKEL, METALL)
			k(x, ly - 0.3, 0.5, 0.06, 0.42, DUNKEL, METALL)
		end
	end

	function B.leeren() table.clear(enden) end -- neue Karte
	return B
end
export type Bausteine = typeof(WB.neu((nil :: any) :: Werkzeug))

return WB
